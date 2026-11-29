# A fullscreen Proton game minimizes itself behind the Steam menu and gamescope never restores it,
# leaving a black screen. Patch from DroidDeck (tools/gamescope/patches/0112); upstream has no fix.
_: _final: prev: {
  gamescope = prev.gamescope.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./gamescope-restore-iconified-game.patch];
  });
}
