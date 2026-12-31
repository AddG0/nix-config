# Screenshots via slurp (region picker) and grim (grabber), cursor included; hyprshot's wrapper pins the real grim on PATH, so it can't be shadowed.
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib.custom.hyprland) bind exec;
  screenshot = import ./screenshot.nix {
    inherit pkgs;
    colors = config.lib.stylix.colors;
  };
in {
  wayland.windowManager.hyprland.settings = {
    bind = [
      (bind "Print" (exec "${screenshot}/bin/screenshot -m output"))
      (bind "SUPER + Print" (exec "${screenshot}/bin/screenshot -m region"))
    ];
    # No fade on the freeze or slurp ("selection"): grim grabs right after slurp exits, so a fading dim would land in the shot.
    layer_rule = [
      {
        match.namespace = "^(hyprpicker|selection)$";
        no_anim = true;
      }
    ];
  };
}
