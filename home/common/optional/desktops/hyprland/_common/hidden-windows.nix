# Floats every window tagged `hidden` on the special workspace; hide one with `tag +hidden, match:class ^(App)$`, not its own rules.
{lib, ...}: {
  # mkAfter: Hyprland applies rules in order, so these must follow the rules that add the tag.
  wayland.windowManager.hyprland.settings.windowrule = lib.mkAfter [
    "workspace special silent, match:tag hidden"
    "float on, match:tag hidden"
  ];
}
