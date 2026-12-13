# Baballonia eye tracking from Nix: the app, run as a user service for each SteamVR session, and its settings.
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
  inherit (config.programs.steamvr.session) target;
in {
  options.programs.baballonia = {
    enable = lib.mkEnableOption "Baballonia, started with each SteamVR session and stopped with it";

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

      # Its own SteamVR start registers the read-only store copy, which cannot run; the service below starts it instead.
      programs.baballonia.settings.AppSettings_SteamVRAutoStart = false;

      programs.steamvr.session.enable = true;

      systemd.user.services.baballonia = {
        Unit = {
          Description = "Baballonia eye tracking while SteamVR runs";
          After = [target];
          PartOf = [target];
        };
        Service = {
          ExecStart = lib.getExe customPkgs.baballonia;
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = [target];
      };
    })
  ];
}
