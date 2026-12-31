# Crosshair overlay toggle for Hyprland, drawn on the active workspace's monitor.
{
  config,
  lib,
  pkgs,
  customPkgs,
  ...
}: let
  # The active workspace's monitor is where the crosshair is wanted; fall back to the focused one.
  focusedOutput = pkgs.writeShellApplication {
    name = "hypr-focused-output";
    runtimeInputs = [config.wayland.windowManager.hyprland.package pkgs.jq];
    text = ''
      mon=$(hyprctl activeworkspace -j | jq -r '.monitor // empty')
      if [ -z "$mon" ]; then
        mon=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')
      fi
      echo "$mon"
    '';
  };
  toggle = import ./_toggle.nix {
    inherit lib pkgs customPkgs;
    focusedOutput = lib.getExe focusedOutput;
  };
in {
  wayland.windowManager.hyprland.settings = {
    bind = [(lib.custom.hyprland.bind "SUPER + SHIFT + c" (lib.custom.hyprland.exec (lib.getExe toggle)))];
    # Blur smears it; and each reload recreates the surface, which would otherwise slide in from the edge.
    layer_rule = [
      {
        match.namespace = "wlcrosshair";
        blur = false;
        animation = "none";
      }
    ];
  };
}
