# A `_source="cpu"` label showing whole-system CPU use, refreshed each second; WayVR has no label for it as of 26.12.0.
_: _final: prev: {
  wayvr = prev.wayvr.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/add-cpu-label.patch];
  });
}
