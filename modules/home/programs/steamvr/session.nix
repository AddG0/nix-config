# steamvr-session.target, active exactly while SteamVR runs, so per-session helpers are plain user units wanted by it instead of SteamVR overlays.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.steamvr.session;

  watcher = pkgs.writeShellApplication {
    name = "steamvr-session-watcher";
    runtimeInputs = [pkgs.inotify-tools pkgs.jq pkgs.procps pkgs.systemd];
    text = builtins.readFile ./session-watcher.sh;
  };
in {
  options.programs.steamvr.session = {
    enable = lib.mkEnableOption ''
      steamvr-session.target, started when SteamVR starts and stopped once it
      has exited. Units join a session with `WantedBy` and `PartOf` on
      {option}`programs.steamvr.session.target`
    '';

    target = lib.mkOption {
      type = lib.types.str;
      default = "steamvr-session.target";
      readOnly = true;
      description = "The user target active while SteamVR runs.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.user = {
      targets.steamvr-session.Unit.Description = "SteamVR is running";

      services.steamvr-session-watcher = {
        Unit = {
          Description = "Start ${cfg.target} while SteamVR runs";
          # Session units talk to the compositor, whose environment reaches the user manager with the graphical session.
          After = ["graphical-session.target"];
          PartOf = ["graphical-session.target"];
        };
        Service = {
          ExecStart = "${lib.getExe watcher} ${cfg.target}";
          # A restart mid-session leaves the target running; the new watcher picks the session up.
          Restart = "always";
          RestartSec = 5;
        };
        Install.WantedBy = ["graphical-session.target"];
      };
    };
  };
}
