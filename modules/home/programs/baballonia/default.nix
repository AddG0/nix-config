# Baballonia eye tracking from Nix: the app, run for each SteamVR session from SteamVR's own start, and its settings.
{
  customLib,
  customPkgs,
  ...
}: {
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.baballonia;

  session = pkgs.writeShellApplication {
    name = "baballonia-steamvr-session";
    runtimeInputs = [customPkgs.baballonia pkgs.procps];
    text = builtins.readFile ./steamvr-session.sh;
  };
in {
  options.programs.baballonia = {
    enable = lib.mkEnableOption "Baballonia, started by SteamVR and stopped with it";

    settings = lib.mkOption {
      inherit ((pkgs.formats.json {})) type;
      default = {};
      example = {AppSettings_UseDFR = true;};
      description = ''
        Settings written into Baballonia's
        `~/.config/ProjectBabble/ApplicationData/LocalSettings.json`, by their
        key in that file.

        Each activation merges them in, overwriting any change made in
        Baballonia for those keys. A key later removed from here is deleted from
        the file, so Baballonia goes back to its default. Everything else,
        including camera crops and the calibrated model Baballonia saves, is
        left alone. Nothing happens until Baballonia has run once and created
        the file.
      '';
    };
  };

  config = lib.mkMerge [
    {
      home.activation.baballoniaSettings = lib.hm.dag.entryAfter ["writeBoundary"] (customLib.mkJsonSettingsMerge {
        inherit pkgs;
        name = "baballonia-settings";
        file = "${config.xdg.configHome}/ProjectBabble/ApplicationData/LocalSettings.json";
        inherit (cfg) settings;
        stateHome = config.xdg.stateHome;
      });
    }
    (lib.mkIf cfg.enable {
      home.packages = [customPkgs.baballonia];

      # Started by the SteamVR entry below instead.
      programs.baballonia.settings.AppSettings_SteamVRAutoStart = false;

      programs.steamvr.autolaunch."addg.baballonia-session" = {
        name = "Baballonia eye tracking";
        description = "Restarts the baballonia user service";
        launcher = pkgs.writeShellApplication {
          name = "baballonia-steamvr-start";
          text = ''
            # vrserver hands its children the Steam runtime's libraries, which would shadow systemctl's own.
            unset LD_LIBRARY_PATH LD_PRELOAD
            # A restart gives Baballonia a fresh gaze link; the session script stops it when vrserver exits.
            ${pkgs.systemd}/bin/systemctl --user restart baballonia.service
            # SteamVR relaunches an auto-launched overlay that exits, so this stays until SteamVR ends it.
            exec ${pkgs.coreutils}/bin/sleep infinity
          '';
        };
      };

      systemd.user.services.baballonia = {
        Unit.Description = "Baballonia eye tracking for the current SteamVR session";
        Service.ExecStart = lib.getExe session;
      };
    })
  ];
}
