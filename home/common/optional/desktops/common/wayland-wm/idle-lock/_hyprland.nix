{lib, ...}: {
  wayland.windowManager.hyprland.settings.bind = [
    (lib.custom.hyprland.bind "SUPER + escape" (lib.custom.hyprland.exec "pidof hyprlock || hyprlock"))
  ];
}
