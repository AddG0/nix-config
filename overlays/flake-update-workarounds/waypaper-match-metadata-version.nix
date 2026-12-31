# waypaper 2.8's source still says `__version__ = "2.7"`, so the metadata check rejects it.
# CHECK-ATTR: waypaper
_: _final: prev: {
  waypaper = prev.waypaper.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace waypaper/__main__.py \
          --replace-fail '__version__ = "2.7"' '__version__ = "${old.version}"'
      '';
  });
}
