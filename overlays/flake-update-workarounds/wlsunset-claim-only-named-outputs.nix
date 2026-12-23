# wlsunset 0.4.0 takes gamma control of every output even with `-o`, so the first
# per-monitor wlsunset@ (ADR 0032) locks the rest out. Backport of upstream 8b5018b.
# CHECK-RUNTIME: fixed upstream once a release after 0.4.0 includes 8b5018b ("Fix conflicts when running multiple wlsunset instances").
_: _final: prev: {
  wlsunset = prev.wlsunset.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./wlsunset-claim-only-named-outputs.patch];
  });
}
