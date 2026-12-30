# RLBotGUI, the match launcher for RLBot's Rocket League bots (Wails v3, hence WebKitGTK); it only dials the server at 127.0.0.1:23234, never starts one.
{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  autoPatchelfHook,
  wrapGAppsHook3,
  webkitgtk_4_1,
  gtk3,
  libsoup_3,
  glib,
  gdk-pixbuf,
  zenity,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "rlbot-gui";
  version = "beta26";

  src = fetchurl {
    url = "https://github.com/RLBot/gui/releases/download/${finalAttrs.version}/rlbotgui";
    hash = "sha256-DQNPBnr0ygo7w3nAUpo6hDFJwPQHR1E4mkWVw4RtcTo=";
  };

  dontUnpack = true;

  nativeBuildInputs = [makeWrapper autoPatchelfHook wrapGAppsHook3];
  buildInputs = [webkitgtk_4_1 gtk3 libsoup_3 glib gdk-pixbuf];

  # Upstream wants zenity, matedialog or qarma on PATH for file pickers.
  gappsWrapperArgs = ["--prefix" "PATH" ":" (lib.makeBinPath [zenity])];

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/rlbotgui"
    runHook postInstall
  '';

  meta = {
    description = "Official GUI for the RLBot v5 framework";
    homepage = "https://github.com/RLBot/gui";
    license = lib.licenses.mit;
    platforms = ["x86_64-linux"];
    mainProgram = "rlbotgui";
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
  };

  # Upstream tags releases as betaN, which nix-update treats as unstable.
  passthru.nixUpdate.version = "unstable";
})
