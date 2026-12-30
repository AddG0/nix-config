# Screenshots via slurp (region picker) and grim (grabber), cursor included; hyprshot's wrapper pins the real grim on PATH, so it can't be shadowed.
{
  config,
  pkgs,
  ...
}: let
  screenshot = import ./screenshot.nix {
    inherit pkgs;
    colors = config.lib.stylix.colors;
  };
in {
  wayland.windowManager.hyprland.settings = {
    bind = [
      ",PRINT,exec,${screenshot}/bin/screenshot -m output"
      "SUPER,PRINT,exec,${screenshot}/bin/screenshot -m region"
    ];
    # No fade on the freeze or slurp ("selection"): grim grabs right after slurp exits, so a fading dim would land in the shot.
    layerrule = ["no_anim on, match:namespace ^(hyprpicker|selection)$"];
  };
}
