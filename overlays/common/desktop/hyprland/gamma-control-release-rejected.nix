# A rejected gamma control never left Hyprland's list, so it blocked that monitor's night light until Hyprland restarted.
_: _final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
  hyprland = prev.hyprland.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/gamma-control-release-rejected.patch];
  });
}
