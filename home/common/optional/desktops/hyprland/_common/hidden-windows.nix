# Floats every window tagged `hidden` on the special workspace; hide one with `{match.class = "^(App)$"; tag = "+hidden";}`, not its own rules.
{lib, ...}: {
  # mkAfter: Hyprland applies rules in order, so this must follow the rules that add the tag.
  wayland.windowManager.hyprland.settings.window_rule = lib.mkAfter [
    {
      match.tag = "hidden";
      workspace = "special silent";
      float = true;
    }
  ];
}
