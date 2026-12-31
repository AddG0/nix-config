# Installs `hypr-monitor-control` with the declared layout its `recover` restores.
{
  lib,
  config,
  customPkgs,
  ...
}: let
  hyprLib = import ./lib.nix {inherit lib;};
  primaryNames = map (m: m.output) (builtins.filter (m: m.primary) config.display.monitors);

  monitor = customPkgs.hypr-monitor-control.override {
    layout =
      if config.display.monitors == []
      then null
      else {
        primaryMonitor = lib.findFirst (_: true) "" primaryNames;
        workspaceMonitors = map (lib.getAttrs ["workspace" "monitor"]) (hyprLib.pinnedWorkspaces config.wayland.windowManager.hyprland.settings);
      };
  };
in {
  home.packages = [monitor];

  # Re-applies the declared layout when a hot-plug or crashed Sunshine stream wedges it; ./binds.nix reloads Hyprland on the same keys.
  wayland.windowManager.hyprland.settings.bind = [
    (lib.custom.hyprland.bind "SUPER + SHIFT + r" (lib.custom.hyprland.exec "${lib.getExe monitor} recover"))
  ];
}
