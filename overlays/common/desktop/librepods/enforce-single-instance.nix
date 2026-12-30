# librepods (AirPods features on Linux) unlinks /tmp/app_server right before probing it, so every launch starts another copy (linux/main.cpp, v1.0.0-rc1).
_: _final: prev:
prev.lib.optionalAttrs (prev ? librepods) {
  librepods = prev.librepods.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/enforce-single-instance.patch];
  });
}
