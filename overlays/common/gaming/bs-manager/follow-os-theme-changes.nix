# BSManager reads the OS dark preference once at startup, before Linux's portal has answered, so "OS default" opens light.
_: _final: prev: {
  bs-manager = prev.bs-manager.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/follow-os-theme-changes.patch];
  });
}
