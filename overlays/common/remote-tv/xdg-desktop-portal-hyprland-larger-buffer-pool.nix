# A bigger screencast buffer pool, as 4 is too few for high-resolution casts (see the patch header); an overlay so it replaces programs.hyprland's xdph instead of adding one.
_: _final: prev:
prev.lib.optionalAttrs (prev ? xdg-desktop-portal-hyprland) {
  xdg-desktop-portal-hyprland = prev.xdg-desktop-portal-hyprland.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./xdg-desktop-portal-hyprland-larger-buffer-pool.patch];
  });
}
