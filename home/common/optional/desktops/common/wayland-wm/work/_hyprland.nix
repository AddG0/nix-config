{
  lib,
  pkgs,
  ...
}: let
  inherit (lib.custom.hyprland) bind bindWith exec onStart;
  repeating = bindWith {repeating = true;};
  locked = bindWith {locked = true;};
in {
  wayland.windowManager.hyprland.settings = {
    on = map onStart [
      "waybar"
      "${pkgs.blueman}/bin/blueman-applet"
      "${pkgs.mako}/bin/mako"
    ];
    bind = [
      (bind "SUPER + space" (exec "wofi --show drun"))
      (repeating "XF86AudioRaiseVolume" (exec "swayosd-client --output-volume raise"))
      (repeating "XF86AudioLowerVolume" (exec "swayosd-client --output-volume lower"))
      (repeating "XF86MonBrightnessUp" (exec "swayosd-client --brightness raise"))
      (repeating "XF86MonBrightnessDown" (exec "swayosd-client --brightness lower"))
      (locked "XF86AudioMute" (exec "swayosd-client --output-volume mute-toggle"))
      (locked "XF86AudioMicMute" (exec "swayosd-client --input-volume mute-toggle"))
    ];
  };
}
