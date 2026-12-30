# The personal Wayland session kit: Noctalia (bar, panels, notifications), walker (launcher), hyprlock and wallpapers.
{
  lib,
  pkgs,
  ...
}: {
  assertions = [(lib.hm.assertions.assertPlatform "home.desktops.common.wayland-wm.personal" pkgs lib.platforms.linux)];

  imports = [
    ./visuals.nix
    ./noctalia
    ./walker.nix
    ./hyprlock.nix
    ./wallpaper-defaults.nix
  ];
}
