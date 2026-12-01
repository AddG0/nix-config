# Runs the Wooting Background Service in its own network namespace so its
# hardcoded gRPC port 50052, which other gRPC dev servers default to, stays free
# on the host. Wootility can no longer reach it to change its settings, and it
# loses internet (update checks, Steam icons); Light Indicator still feeds the
# keyboard over USB, and the volume source over the PipeWire socket.
_: _final: prev: {
  addg = prev.addg.overrideScope (_: aprev: {
    wooting-bg-service = aprev.wooting-bg-service.overrideAttrs (o: {
      extraBwrapArgs = (o.extraBwrapArgs or []) ++ ["--unshare-net"];
    });
  });
}
