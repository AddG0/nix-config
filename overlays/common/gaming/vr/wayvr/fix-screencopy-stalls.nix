# WayVR's screencopy capture can freeze a monitor for good: it drops a frame request made while the last frame's thread is exiting, and waits for a frame's later events without reading Hyprland's socket. Not fixed upstream as of 26.8.0.
_: _final: prev: {
  wayvr = prev.wayvr.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/fix-screencopy-stalls.patch];
  });
}
