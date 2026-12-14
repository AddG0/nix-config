# BSManager runs Proton directly, and Proton sets up OpenXR only if SteamVR is already running, which Steam would have started.
_: _final: prev: {
  bs-manager = prev.bs-manager.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/start-steamvr-before-launch.patch];
  });
}
