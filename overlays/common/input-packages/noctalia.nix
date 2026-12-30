{inputs, ...}: _final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
  # Stop noctalia (the desktop shell) locking on logind's Lock signal so hyprlock is the sole locker.
  noctalia = inputs.noctalia.packages.${prev.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace src/app/application_ui.cpp \
          --replace-fail 'm_lockScreen.lock();' \
            '(void)0; // nix-config: hyprlock owns session locking; noctalia logind auto-lock disabled'
      '';
  });
}
