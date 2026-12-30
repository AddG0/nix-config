# The AppImage of Helium, a privacy-focused Chromium browser, wrapped with its desktop entry and icon.
{
  lib,
  appimageTools,
  fetchurl,
  ...
}: let
  pname = "helium";
  version = "0.23.4.1";

  src = fetchurl {
    url = "https://github.com/imputnet/helium-linux/releases/download/${version}/helium-${version}-x86_64.AppImage";
    sha256 = "sha256-6ZR36v3U5pecXNxpZRzKapBGi9h7g8PgeKO6KVoDaZs=";
  };

  appimageContents = appimageTools.extract {
    inherit pname version src;
  };
in
  appimageTools.wrapType2 {
    inherit pname version src;

    extraInstallCommands = ''
      install -Dm644 ${appimageContents}/helium.desktop $out/share/applications/helium.desktop
      install -Dm644 ${appimageContents}/usr/share/icons/hicolor/256x256/apps/helium.png \
        $out/share/icons/hicolor/256x256/apps/helium.png
    '';

    meta = with lib; {
      description = "The Chromium-based web browser made for people, with love. Best privacy by default, unbiased ad-blocking, no bloat and no noise";
      longDescription = ''
        Helium is a Chromium-based web browser based on ungoogled-chromium.
        It provides the best privacy by default with unbiased ad-blocking,
        no Google bloat, and no unnecessary features.
      '';
      homepage = "https://helium.computer/";
      downloadPage = "https://github.com/imputnet/helium-linux/releases";
      changelog = "https://github.com/imputnet/helium-linux/releases/tag/${version}";
      license = licenses.gpl3Only;
      maintainers = [];
      platforms = ["x86_64-linux"];
      mainProgram = "helium";
      sourceProvenance = with sourceTypes; [binaryNativeCode];
    };
  }
