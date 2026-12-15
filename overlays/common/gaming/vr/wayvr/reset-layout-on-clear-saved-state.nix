# The dashboard's "Clear saved state" only deleted the layout file, which WayVR rewrote from memory on exit; it now restarts WayVR without it, so every overlay is back at its default place. Not fixed upstream as of 26.12.0.
_: _final: prev: {
  wayvr = prev.wayvr.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/reset-layout-on-clear-saved-state.patch];
  });
}
