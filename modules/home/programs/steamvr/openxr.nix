# Makes SteamVR the OpenXR runtime while it runs, which SteamVR itself only does, permanently, from its settings' button.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.steamvr;
  runtime = "${config.xdg.dataHome}/Steam/steamapps/common/SteamVR/steamxr_linux64.json";
  active = "${config.xdg.configHome}/openxr/1/active_runtime.json";
in {
  options.programs.steamvr.openxr.enable = lib.mkEnableOption ''
    SteamVR as the OpenXR runtime while SteamVR runs, so OpenXR games such as
    Beat Saber find it. Outside a SteamVR session there is no runtime, since
    GE-Proton's OpenXR probe starts SteamVR for any game that finds one
    (proton-ge-custom#942, #1104), as Valve's Proton never does
  '';

  config = lib.mkIf cfg.openxr.enable {
    programs.steamvr.session.enable = true;

    systemd.user.services.steamvr-openxr-runtime = {
      Unit = {
        Description = "SteamVR as the OpenXR runtime while it runs";
        # In place before the session counts as started, so a game launched from the headset finds it.
        Before = [cfg.session.target];
        PartOf = [cfg.session.target];
      };
      Service = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${dirOf active}";
        # Replaces the plain file SteamVR's "Set as OpenXR runtime" button writes.
        ExecStart = "${pkgs.coreutils}/bin/ln -sfn ${runtime} ${active}";
        ExecStop = "${pkgs.coreutils}/bin/rm -f ${active}";
      };
      Install.WantedBy = [cfg.session.target];
    };
  };
}
