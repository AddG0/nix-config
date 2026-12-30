# Every MR feature shells out to glab, the GitLab CLI, which nixpkgs leaves off the wrapper's PATH (enableGitLab).
_: _final: prev: {
  t3code = prev.t3code.override {
    enableGitLab = true;
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
