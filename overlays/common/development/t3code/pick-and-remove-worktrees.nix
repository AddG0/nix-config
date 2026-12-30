# A worktree picker (existing worktrees, any branch) and removal of a settled thread's last worktree; drop once t3code ships one. A .patch, see README.md.
# Upstream's own cleanup skips worktrees outside its managed folder, where place-worktrees-beside-clone.nix puts them.
_: _final: prev: {
  t3code = prev.t3code.override {
    t3code-unwrapped = prev.t3code.unwrapped.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./patches/pick-and-remove-worktrees.patch];
    });
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
