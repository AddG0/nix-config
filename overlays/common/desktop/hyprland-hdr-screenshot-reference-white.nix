# Screenshots of HDR windows on an HDR output came out ~2.5x too bright and clipped:
# Hyprland's SDR capture copy put HDR white at 80 nits instead of 203. See the patch.
_: _final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
  hyprland = prev.hyprland.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./hyprland-hdr-screenshot-reference-white.patch];
  });
}
