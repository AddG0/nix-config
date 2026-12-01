# Notification toasts get a lighter fill and the shell drop shadow, so they lift off same-colored windows.
_: _final: prev:
prev.lib.optionalAttrs (prev ? noctalia) {
  noctalia = prev.noctalia.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./noctalia-notification-raised-card.patch];
  });
}
