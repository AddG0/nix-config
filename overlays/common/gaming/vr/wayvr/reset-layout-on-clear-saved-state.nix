# WayVR's "Clear saved state" only deleted the layout file, which it rewrote from memory on exit; now it restarts without it. Unfixed upstream as of 26.12.0.
_: _final: prev: {
  wayvr = prev.wayvr.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/reset-layout-on-clear-saved-state.patch];
  });
}
