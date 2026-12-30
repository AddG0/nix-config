# Clicking a toast focuses its app over wlr foreign-toplevel, like the dock, rather than trusting xdg-activation, which Hyprland's focus_on_activate gates.
_: _final: prev:
prev.lib.optionalAttrs (prev ? noctalia) {
  noctalia = prev.noctalia.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/notification-focus-app.patch];
  });
}
