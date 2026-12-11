# go-bsb-cams blocks forever once the cameras stop sending; exiting lets its service restart them.
_: _final: prev: {
  addg = prev.addg.overrideScope (_: aprev: {
    go-bsb-cams = aprev.go-bsb-cams.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./patches/exit-when-stalled.patch];
    });
  });
}
