# Windows tagged `hidden` open out of sight on the special workspace, floating.
{lib, ...}: {
  # mkAfter: Hyprland applies rules in order, so these must follow the rules that add the tag.
  wayland.windowManager.hyprland.settings.windowrule = lib.mkAfter [
    "workspace special silent, match:tag hidden"
    "float on, match:tag hidden"
  ];
}
