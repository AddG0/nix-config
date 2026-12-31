# Steam's Hyprland window rules.
{
  config,
  lib,
  ...
}: let
  primaryMonitor = lib.findFirst (m: m.primary) null config.display.monitors;
in {
  wayland.windowManager.hyprland.settings.window_rule =
    [
      # Steam maps this dialog as a normal window, so it tiles full-height.
      {
        match = {
          class = "^([Ss]team)$";
          title = "^(Authorize Device)$";
        };
        float = true;
        center = true;
      }
      {
        match.title = "^(ProtonFixes)$";
        float = true;
      }
      # BepInEx's console; class too, since gamescope's window can map with the same title.
      {
        match = {
          class = "^(steam_app_1966720)$";
          title = ".*Lethal Company\\.exe";
        };
        tag = "+hidden";
      }
    ]
    # Steam toasts ignore the X11 primary; without "silent" they drag the cursor along.
    ++ lib.optional (primaryMonitor != null) {
      match.title = "^(notificationtoasts.*)$";
      float = true;
      monitor = "${primaryMonitor.output} silent";
      move = ["monitor_w-window_w-20" "monitor_h-window_h-20"];
    };
}
