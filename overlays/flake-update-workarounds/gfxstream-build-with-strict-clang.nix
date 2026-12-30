# gfxstream casts a pointer to the wrong type, which nixpkgs' new clang refuses on macOS; colima needs it through krunkit. Port of nixpkgs#607718.
# CHECK-RUNTIME: drop once nixpkgs#607718 is in the pinned nixpkgs (its gfxstream/package.nix then mentions MacNative.m).
_: _final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  gfxstream = prev.gfxstream.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace host/gl/glestranslator/EGL/MacNative.m \
          --replace-fail 'IOSurfaceRef* surface = (IOSurfaceRef*)iosurface;' 'IOSurfaceRef surface = (IOSurfaceRef)iosurface;'
      '';
  });
}
