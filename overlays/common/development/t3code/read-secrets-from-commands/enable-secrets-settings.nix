# Builds the Settings → Secrets UI that T3CODE_FEATURE_SECRETS gates, the way into command-provider.nix; drop once upstream enables it.
_: _final: prev: {
  t3code = prev.t3code.override {
    t3code-unwrapped = prev.t3code.unwrapped.overrideAttrs (old: {
      env = (old.env or {}) // {T3CODE_FEATURE_SECRETS = "1";};
    });
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
