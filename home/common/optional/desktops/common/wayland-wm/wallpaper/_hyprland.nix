{
  config,
  lib,
  ...
}: {
  wayland.windowManager.hyprland = {
    # Not SUPER+SHIFT+W: it sits beside SUPER+SHIFT+E (exit), and a slip there is unrecoverable.
    settings.bind = ["SUPER,w,exec,${lib.getExe config.wallpapers.picker}"];

    # Hyprland #9408: its texture expansion draws wpaperd wrong on rotated outputs.
    settings.render.expand_undersized_textures = false;

    settings.windowrule = [
      "float on, match:title ^(Wallpaper picker)$"
      "size 1600 900, match:title ^(Wallpaper picker)$"
      "center 1, match:title ^(Wallpaper picker)$"
    ];
  };
}
