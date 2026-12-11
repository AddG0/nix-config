# go-bsb-cams' MJPEG server sleeps 50 ms per client frame and drops what arrives meanwhile, capping the 90 fps cameras near 9.
_: _final: prev: {
  addg = prev.addg.overrideScope (_: aprev: {
    go-bsb-cams = aprev.go-bsb-cams.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./patches/drop-frame-interval.patch];
    });
  });
}
