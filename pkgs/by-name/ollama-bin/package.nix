# Ollama's official macOS build, which carries the MLX runner nixpkgs' source build disables.
{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
}:
stdenvNoCC.mkDerivation rec {
  pname = "ollama-bin";
  version = "0.40.26";

  src = fetchurl {
    url = "https://github.com/ollama/ollama/releases/download/v${version}/ollama-darwin.tgz";
    hash = "sha256-k5gpTGdZWcvg4BqodoLcAe/TajjTB+qnzhukuuBAqzw=";
  };

  dontUnpack = true;
  nativeBuildInputs = [makeWrapper];
  # Fixup would strip and rewrite Mach-O files, breaking Ollama's code signature.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/ollama $out/bin
    tar -xzf $src -C $out/lib/ollama
    # The binary finds its runners and dylibs beside its real path, so exec it rather than symlink it.
    makeWrapper $out/lib/ollama/ollama $out/bin/ollama
    runHook postInstall
  '';

  meta = {
    description = "Ollama's official macOS build, with the MLX runner for Apple Silicon";
    homepage = "https://github.com/ollama/ollama";
    license = lib.licenses.mit;
    platforms = ["aarch64-darwin"];
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "ollama";
  };
}
