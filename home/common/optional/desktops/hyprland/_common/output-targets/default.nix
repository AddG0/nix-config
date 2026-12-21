# Publishes each monitor Hyprland shows as output@<monitor>.target, and one showing a game as game-on-output@<monitor>.target, so per-monitor units hang off them. Why: ADR 0032.
{
  config,
  pkgs,
  lib,
  ...
}: let
  watcher = pkgs.callPackage ./watcher.nix {hyprland = config.wayland.windowManager.hyprland.package;};
in {
  systemd.user = {
    targets = {
      "output@".Unit = {
        Description = "Hyprland shows monitor %i";
        PartOf = [config.lib.hyprland.sessionUnit];
      };
      "game-on-output@".Unit = {
        Description = "A game shows on monitor %i";
        PartOf = ["output@%i.target"];
        After = ["output@%i.target"];
      };
    };

    services.hyprland-output-targets = lib.mkMerge [
      config.lib.hyprland.startWithHyprland
      {
        Unit = {
          Description = "Publish Hyprland's monitors, and those showing a game, as systemd targets";
          # HYPRLAND_INSTANCE_SIGNATURE reaches the user manager only once the session is up.
          After = ["graphical-session.target"];
        };
        Service = {
          ExecStart = lib.getExe watcher;
          Restart = "on-failure";
          RestartSec = 5;
        };
      }
    ];
  };
}
