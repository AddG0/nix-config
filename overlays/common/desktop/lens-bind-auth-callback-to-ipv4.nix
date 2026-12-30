# Lens (a Kubernetes IDE): its cloud auth callback binds ::1 while a v4-only browser dials 127.0.0.1; see the .py.
# The fix is inside the AppImage, so this rebuilds the wrapper like nixpkgs' le/lens/linux.nix; re-check that file on bumps.
_: _final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
  lens = let
    inherit (prev.lens) pname version src;

    contents = prev.appimageTools.extract {
      inherit pname version src;
      postExtract = ''
        ${prev.python3.interpreter} ${./lens-bind-auth-callback-to-ipv4.py} \
          "$out/resources/app.asar"
      '';
    };
  in
    prev.appimageTools.wrapAppImage {
      inherit pname version contents;
      inherit (prev.lens) meta;

      passthru = {inherit src;} // (prev.lens.passthru or {});

      nativeBuildInputs = [prev.makeWrapper];

      extraInstallCommands = ''
        wrapProgram $out/bin/${pname} \
          --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
        install -m 444 -D ${contents}/${pname}.desktop \
          $out/share/applications/${pname}.desktop
        install -m 444 -D ${contents}/usr/share/icons/hicolor/512x512/apps/${pname}.png \
          $out/share/icons/hicolor/512x512/apps/${pname}.png
        substituteInPlace $out/share/applications/${pname}.desktop \
          --replace-fail 'Exec=AppRun' 'Exec=${pname}'
      '';

      extraPkgs = pkgs: [pkgs.nss_latest];
    };
}
