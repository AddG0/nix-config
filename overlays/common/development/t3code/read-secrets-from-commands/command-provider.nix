# A `command` secret provider that runs a reference like `ai-proxy token`, uncached so short-lived tokens stay fresh; drop once t3code ships one. A .patch, see ../README.md.
_: _final: prev: {
  t3code = prev.t3code.override {
    t3code-unwrapped = prev.t3code.unwrapped.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./command-provider.patch];
    });
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
