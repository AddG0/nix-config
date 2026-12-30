# WayVR (desktop overlay for VR) could freeze a monitor's capture for good: it dropped requests made while the last frame's thread exited, and waited without reading Hyprland's socket. Unfixed as of 26.8.0.
_: _final: prev: {
  wayvr = prev.wayvr.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/fix-screencopy-stalls.patch];
  });
}
