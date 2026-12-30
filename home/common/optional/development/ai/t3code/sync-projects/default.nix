# Registers ghq clones as t3code projects on a user timer.
{
  config,
  lib,
  pkgs,
  customPkgs,
  ...
}: let
  t3code-sync-projects = pkgs.writeShellApplication {
    name = "t3code-sync-projects";
    runtimeInputs = [pkgs.sqlite pkgs.jq customPkgs.gwq config.programs.t3code.package];
    runtimeEnv.T3CODE_SYNC_UNMANAGED = lib.replaceStrings ["$HOME"] [config.home.homeDirectory] config.home.sessionVariables.NH_FLAKE;
    text = builtins.readFile ./scripts/sync-projects.sh;
  };
in {
  home.packages = [t3code-sync-projects];

  systemd.user.services.t3code-sync-projects = {
    Unit = {
      Description = "Register ghq clones as t3code projects";
      # Nothing to sync into before t3code's first start.
      ConditionPathExists = "%h/.t3/userdata/statev2.sqlite";
    };
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe t3code-sync-projects;
    };
  };

  systemd.user.timers.t3code-sync-projects = {
    Unit.Description = "Periodic ghq → t3code project sync";
    Timer = {
      OnStartupSec = "2m";
      OnUnitActiveSec = "15m";
    };
    Install.WantedBy = ["timers.target"];
  };
}
