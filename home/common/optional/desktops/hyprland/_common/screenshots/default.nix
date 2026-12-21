# Screenshot setup: a direct slurp + grim pipeline. Every shot includes the cursor.
#
# Why we don't wrap hyprshot: hyprshot's Nix wrapper forcefully prepends
# grim's real /nix/store path to PATH on every invocation, so PATH-shadow
# tricks (drop a `grim` script in front of PATH) don't work; hyprshot
# always reaches the real grim. Reimplementing the three modes (region,
# output, window) is shorter than fighting the wrapper.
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
      # PRINT               Screenshot monitor under the cursor
      # SUPER+PRINT         Screenshot region
      ",PRINT,exec,${screenshot}/bin/screenshot -m output"
      "SUPER,PRINT,exec,${screenshot}/bin/screenshot -m region"
    ];
    # No fade on the freeze or slurp ("selection"): grim grabs right after slurp exits, so a fading dim would land in the shot.
    layerrule = ["no_anim on, match:namespace ^(hyprpicker|selection)$"];
  };
}
