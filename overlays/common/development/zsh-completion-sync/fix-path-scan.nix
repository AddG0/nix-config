# zsh-completion-sync loads completions as PATH changes (`zstyle ':completion-sync:path' enabled true`); that scan has four bugs, described in the patch headers.
# Drop once fixed in BronzeDeer/zsh-completion-sync.
_: _final: prev: {
  zsh-completion-sync = prev.zsh-completion-sync.overrideAttrs (old: {
    patches =
      (old.patches or [])
      ++ [
        ./patches/add-scanned-dir-on-first-run.patch
        ./patches/keep-path-order-and-rescan.patch
        ./patches/dedupe-against-resolved-fpath.patch
      ];
  });
}
