# BSManager's launch options live in the UI's localStorage, out of Nix's reach; a "launch-wrapper" in its config.json now goes in front of Proton when Beat Saber starts, so Nix can give it gamemoderun and a game scope.
_: _final: prev: {
  bs-manager = prev.bs-manager.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/run-the-game-through-a-launch-wrapper.patch];
  });
}
