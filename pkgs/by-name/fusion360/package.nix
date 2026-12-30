# Autodesk Fusion 360 under Wine, set up by ./fusion360.sh; Fusion itself can't be in the store, so the first run installs it into a prefix under $HOME.
{
  lib,
  stdenvNoCC,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  p7zip,
  wineWow64Packages,
  winetricks,
  curl,
  wget,
  cabextract,
  unzip,
  samba,
  gnused,
  gnugrep,
  gawk,
  coreutils,
  findutils,
}: let
  # Wine 11, as Fusion's Chromium UI can't init its GPU command buffer on 10.x with an RTX 5090. The launcher forces OpenGL to llvmpipe,
  # or the Chromium panels go black; the 3D viewport stays on the GPU through DXVK (Direct3D on Vulkan).
  wine = wineWow64Packages.stable; # WARNING: segfaulted on Fusion's first-run installers, so a fresh --reinstall may fail.

  runtimeDeps = [
    wine
    winetricks
    curl
    wget
    cabextract
    unzip
    p7zip
    samba # winbind for Fusion's network auth
    gnused
    gnugrep
    gawk
    coreutils
    findutils
  ];
in
  stdenvNoCC.mkDerivation {
    pname = "fusion360";
    version = "1.0.0";

    dontUnpack = true;

    nativeBuildInputs = [makeWrapper copyDesktopItems];

    desktopItems = [
      (makeDesktopItem {
        name = "fusion360";
        desktopName = "Autodesk Fusion 360";
        comment = "Cloud-based 3D CAD/CAM/CAE (via Wine)";
        exec = "fusion360";
        icon = "fusion360";
        categories = ["Graphics" "Engineering"];
      })
    ];

    dontBuild = true;

    # autodesk_fusion.svg is cryinkfly/Autodesk-Fusion-360-for-Linux's files/setup/resource/graphics/autodesk_fusion.svg.
    installPhase = ''
      runHook preInstall

      install -Dm644 ${./autodesk_fusion.svg} \
        $out/share/icons/hicolor/scalable/apps/fusion360.svg

      # Fusion graphics config: DirectX (DXVK) renderer for the 3D viewport and the
      # gl backend for the embedded Chromium panels - see configure_graphics.
      install -Dm644 ${./NMachineSpecificOptions.xml} \
        $out/share/fusion360/NMachineSpecificOptions.xml

      install -Dm755 ${./fusion360.sh} $out/libexec/fusion360/fusion360.sh
      substituteInPlace $out/libexec/fusion360/fusion360.sh \
        --replace-fail '@share@' "$out/share/fusion360"

      makeWrapper $out/libexec/fusion360/fusion360.sh $out/bin/fusion360 \
        --prefix PATH : ${lib.makeBinPath runtimeDeps}

      runHook postInstall
    '';

    passthru.nixUpdate.version = "skip"; # in-tree recipe, no upstream source to follow

    meta = {
      description = "Autodesk Fusion 360 on Linux via Wine (self-contained recipe)";
      longDescription = ''
        Runs Autodesk Fusion 360 under Wine. The first invocation builds a Wine
        prefix under $HOME and installs Fusion (downloads several GB from
        Autodesk); later invocations launch it. The Wine build is pinned by the
        package.
      '';
      homepage = "https://github.com/cryinkfly/Autodesk-Fusion-360-for-Linux";
      # The recipe is MIT; Fusion 360 itself is proprietary.
      license = with lib.licenses; [mit unfree];
      platforms = ["x86_64-linux"];
      mainProgram = "fusion360";
    };
  }
