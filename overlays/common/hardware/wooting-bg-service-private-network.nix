# Own netns so its hardcoded gRPC port 50052 stays free for other dev servers; Wootility then can't configure it and it has no internet, but lighting still works over USB.
_: _final: prev: {
  addg = prev.addg.overrideScope (_: aprev: {
    wooting-bg-service = aprev.wooting-bg-service.overrideAttrs (o: {
      extraBwrapArgs = (o.extraBwrapArgs or []) ++ ["--unshare-net"];
    });
  });
}
