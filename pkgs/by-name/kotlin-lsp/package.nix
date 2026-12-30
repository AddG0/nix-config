# JetBrains' standalone Kotlin LSP, a prebuilt archive with its own JBR and native launcher, both needing autoPatchelf.
{
  lib,
  stdenvNoCC,
  stdenv,
  fetchzip,
  autoPatchelfHook,
  makeWrapper,
  glibc,
  zlib,
  fontconfig,
  freetype,
  alsa-lib,
  libGL,
  glib,
  gtk3,
  libffi,
  cups,
  pango,
  cairo,
  gdk-pixbuf,
  libx11,
  libxext,
  libxrender,
  libxtst,
  libxt,
  libxi,
  libxinerama,
  libxcursor,
  libxrandr,
  libice,
  libsm,
}:
stdenvNoCC.mkDerivation (finalAttrs: let
  # JetBrains ships one archive per linux arch: x86_64 has no suffix, aarch64 adds "-aarch64" before the extension.
  archs = {
    x86_64-linux = {
      suffix = "";
      hash = "sha256-Z7R5PKPcSXOhRgegfg4WAi2qgCNxeDeNsuMjCAvnO4s=";
    };
    aarch64-linux = {
      suffix = "-aarch64";
      hash = "sha256-HSZmdcBJCVrT8aKTytRswFLsEaY1Xf5UwWdN8vCBqEM=";
    };
  };
  arch = archs.${stdenvNoCC.hostPlatform.system} or (throw "kotlin-lsp: no published build for ${stdenvNoCC.hostPlatform.system}");
in {
  pname = "kotlin-lsp";
  # EAP build: hard-expires a few months out, then refuses to start. Re-run update.sh.
  version = "271.4960.0";

  src = fetchzip {
    url = "https://download.jetbrains.com/language-server/kotlin-server/${finalAttrs.version}/kotlin-server-${finalAttrs.version}${arch.suffix}.tar.gz";
    inherit (arch) hash;
  };

  nativeBuildInputs = [autoPatchelfHook makeWrapper];

  buildInputs = [
    (lib.getLib stdenv.cc.cc) # libgcc_s, libstdc++
    glibc
    zlib
    fontconfig
    freetype
    alsa-lib
    libGL
    glib
    gtk3
    libffi
    cups
    pango
    cairo
    gdk-pixbuf
    libx11
    libxext
    libxrender
    libxtst
    libxt
    libxi
    libxinerama
    libxcursor
    libxrandr
    libice
    libsm
  ];

  # The launcher's own musl-gcompat shims reference symbols glibc lacks, and it loads them itself.
  autoPatchelfIgnoreMissingDeps = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/kotlin-lsp $out/bin
    cp -r . $out/share/kotlin-lsp
    # lspconfig's kotlin_lsp invokes `kotlin-lsp --stdio`; expose that name.
    # The native launcher resolves IDE_HOME from its own path, so the tree
    # layout (bin/ jbr/ lib/ plugins/ modules/) must stay intact.
    makeWrapper $out/share/kotlin-lsp/bin/intellij-server $out/bin/kotlin-lsp
    runHook postInstall
  '';

  # JetBrains publishes only some tags to the CDN, so update.sh picks the newest tag that has an artifact.
  passthru.updateScript = [./update.sh];

  meta = {
    description = "Official JetBrains Kotlin Language Server (standalone)";
    homepage = "https://github.com/Kotlin/kotlin-lsp";
    license = lib.licenses.unfree; # bundles proprietary IntelliJ platform
    platforms = builtins.attrNames archs;
    mainProgram = "kotlin-lsp";
  };
})
