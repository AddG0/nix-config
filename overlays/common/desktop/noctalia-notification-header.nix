# Notification toasts show the app name and arrival time above the title, not as a footer.
_: _final: prev:
prev.lib.optionalAttrs (prev ? noctalia) {
  noctalia = prev.noctalia.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./noctalia-notification-header.patch];
  });
}
