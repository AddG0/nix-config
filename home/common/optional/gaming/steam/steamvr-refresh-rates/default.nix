# Drops each monitor with a vrRefreshRate to that rate while SteamVR runs, and back to its declared mode after, under Hyprland or niri.
{
  config,
  lib,
  osConfig ? null,
  pkgs,
  ...
}: let
  hyprLib = import ../../../desktops/hyprland/_common/lib.nix {inherit lib;};
  vrMonitors = lib.filter (m: m.enabled && m.vrRefreshRate != null) config.display.monitors;

  watcherService = {
    sessionUnit,
    backend,
    compositor,
    monitors,
  }: {
    Unit = {
      Description = "Lower monitor refresh rates while SteamVR runs, freeing a display head for the headset";
      # The compositor's socket reaches the user manager only once the session is up.
      After = ["graphical-session.target"];
      PartOf = [sessionUnit];
    };
    Service = {
      ExecStart = "${lib.getExe (pkgs.callPackage ./watcher.nix {inherit backend compositor;})} ${lib.escapeShellArgs monitors}";
      Restart = "on-failure";
      RestartSec = 30;
    };
    Install.WantedBy = [sessionUnit];
  };
in {
  systemd.user.services = lib.mkIf (vrMonitors != []) {
    steamvr-refresh-rates-hyprland = lib.mkIf config.wayland.windowManager.hyprland.enable (watcherService {
      inherit (config.lib.hyprland) sessionUnit;
      backend = ./hyprland.sh;
      compositor = config.wayland.windowManager.hyprland.package;
      monitors = map (m: hyprLib.monitorRuleAt m.vrRefreshRate m) vrMonitors;
    });
    # niri's options exist on every NixOS host, so ask the system whether it runs niri.
    steamvr-refresh-rates-niri = lib.mkIf (osConfig.programs.niri.enable or false) (watcherService {
      sessionUnit = "niri.service";
      backend = ./niri.sh;
      compositor = config.programs.niri.package;
      monitors = map (m: "${m.output} ${toString m.width}x${toString m.height} ${toString m.vrRefreshRate}") vrMonitors;
    });
  };
}
