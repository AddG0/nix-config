# lnav (log viewer) 0.14.0 segfaults in json_append indexing per-file value stats unchecked (mixed ecs_log + logfmt captures); drop once fixed in tstack/lnav.
_: _final: prev: {
  lnav = prev.lnav.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./lnav-json-append-bounds-check.patch];
  });
}
