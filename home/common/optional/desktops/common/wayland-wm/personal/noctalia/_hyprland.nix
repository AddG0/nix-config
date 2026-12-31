{
  config,
  lib,
  ...
}: let
  inherit (lib.custom.hyprland) bind bindWith exec;
  msg = command: exec "${lib.getExe config.programs.noctalia.package} msg ${command}";
in {
  wayland.windowManager.hyprland.settings = {
    bind = [
      # SUPER+C / SUPER+N open the calendar and notifications control-center tabs.
      (bind "SUPER + c" (msg "panel-toggle control-center calendar"))
      (bind "SUPER + n" (msg "panel-toggle control-center notifications"))

      # Noctalia picks backlight or ddcutil per monitor and shows its OSD.
      (bindWith {repeating = true;} "XF86MonBrightnessUp" (msg "brightness-up"))
      (bindWith {repeating = true;} "XF86MonBrightnessDown" (msg "brightness-down"))
    ];

    layer_rule = [
      # Noctalia animates its own panels; Hyprland's layersIn slide would fly them in from the edge.
      {
        match.namespace = "^noctalia-(attached-panel|panel)$";
        no_anim = true;
      }
      # Xray blurs only the wallpaper, so bar and attached panel share a backdrop and meet without a seam.
      {
        match.namespace = "^noctalia-(bar-main|attached-panel)$";
        xray = true;
      }
    ];
  };
}
