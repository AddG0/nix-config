# `ghq migrate` names paths from the insteadOf-rewritten URL, so ssh-alias remotes land under the alias; drop once fixed in x-motemen/ghq.
_: _final: prev: {
  ghq = prev.ghq.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./ghq-migrate-ignore-insteadof.patch];
  });
}
