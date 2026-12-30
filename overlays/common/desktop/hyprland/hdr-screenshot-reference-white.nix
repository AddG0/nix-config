# HDR screenshots came out ~2.5x too bright: Hyprland's SDR capture copy put HDR white at 80 nits instead of 203.
_: _final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
  hyprland = prev.hyprland.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/hdr-screenshot-reference-white.patch];
  });
}
