# BSManager (Beat Saber version and mod manager) keeps launch options in localStorage; a config.json "launch-wrapper" before Proton lets Nix add gamemoderun and a game scope.
_: _final: prev: {
  bs-manager = prev.bs-manager.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/run-the-game-through-a-launch-wrapper.patch];
  });
}
