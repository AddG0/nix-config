# Drops the per-session GitHub star prompt every client would otherwise dismiss on its own; drop once upstream has a setting. Patched in `unwrapped`: see README.md.
_: _final: prev: let
  inherit (prev.lib) escapeShellArg;

  starPromptAnchor = "void recordPromptSent(environmentId);";
in {
  t3code = prev.t3code.override {
    t3code-unwrapped = prev.t3code.unwrapped.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace apps/web/src/components/chat/useComposerSend.ts \
            --replace-fail ${escapeShellArg starPromptAnchor} ""
        '';
    });
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
