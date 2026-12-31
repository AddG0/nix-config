{
  config,
  lib,
  ...
}: {
  wayland.windowManager.hyprland.settings = {
    # Not SUPER+SHIFT+W: it sits beside SUPER+SHIFT+E (exit), and a slip there is unrecoverable.
    bind = [(lib.custom.hyprland.bind "SUPER + w" (lib.custom.hyprland.exec (lib.getExe config.wallpapers.picker)))];

    # Hyprland #9408: its texture expansion draws wpaperd wrong on rotated outputs.
    config.render.expand_undersized_textures = false;

    window_rule = [
      {
        match.title = "^(Wallpaper picker)$";
        float = true;
        size = [1600 900];
        center = true;
      }
    ];
  };
}
