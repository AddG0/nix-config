# wayscriber (on-screen annotation) shells out to grim/slurp to capture, which its PATH under systemd lacks.
# The unwrapped package comes from `final` so later overlays can patch it; overriding the symlinkJoin can't reach it.
{inputs, ...}: final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
  wayscriber-unwrapped = inputs.wayscriber.packages.${prev.stdenv.hostPlatform.system}.default;

  wayscriber = prev.symlinkJoin {
    inherit (final.wayscriber-unwrapped) name;
    paths = [final.wayscriber-unwrapped];
    nativeBuildInputs = [prev.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/wayscriber \
        --prefix PATH : ${prev.lib.makeBinPath [prev.grim prev.slurp prev.wl-clipboard]}
    '';
  };
}
