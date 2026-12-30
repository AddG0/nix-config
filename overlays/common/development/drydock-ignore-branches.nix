# drydock (a TUI of unpushed work across repos) gets `status.ignore_branches`: CI rebuilds `nightly`, so every copy reads unpushed. Drop if yetidevworks/drydock adds it.
_: _final: prev: {
  addg = prev.addg.overrideScope (_: aprev: {
    drydock = aprev.drydock.overrideAttrs (o: {
      patches = (o.patches or []) ++ [./drydock-ignore-branches.patch];
    });
  });
}
