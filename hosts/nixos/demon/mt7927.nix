# demon's onboard MediaTek MT7927 Wi-Fi 7: mainline drives it since 7.2, so mt7925e is built out of tree only for jetm's AP-mode patches, plus MT6639 firmware from ASUS's driver package.
{
  inputs,
  config,
  pkgs,
  lib,
  ...
}: let
  kernel = config.boot.kernelPackages.kernel;

  # Clang from the kernel's own nixpkgs at the kernel's major — same-version drift breaks objtool.
  cachyosLlvm =
    inputs.nix-cachyos-kernel.inputs.nixpkgs.legacyPackages
    .${pkgs.stdenv.hostPlatform.system}."llvmPackages_${lib.versions.major kernel.stdenv.cc.version}";

  # Mainline version whose mt76 source jetm's patches apply onto.
  mt76Kver = "7.4";
  kernelSrc = pkgs.fetchurl {
    url = "mirror://kernel/linux/kernel/v7.x/linux-${mt76Kver}.tar.xz";
    hash = "sha256-WeSkSScQEgwru7QwiiMBN9QOXDrd/aZW70QxU/AsXbY=";
  };

  # A fixed-output derivation, as ASUS signs an expiring CDN URL fetchurl can't produce; if ASUS pulls the file, `nix store add-file` a saved copy.
  # Not requireFile: nothing roots its store path, so garbage collection deleted it and broke the build.
  driverZipName = "DRV_WiFi_MTK_MT7925_MT7927_TP_W11_64_V5603998_20250709R.zip";
  driverZip =
    pkgs.runCommand driverZipName {
      outputHashAlgo = "sha256";
      outputHashMode = "flat";
      outputHash = "sha256-s3f/+iggi7FnGg6yGchMYvukzW+SFht05LCQlHYwfMg=";

      nativeBuildInputs = [pkgs.curl pkgs.jq];
      impureEnvVars = lib.fetchers.proxyImpureEnvVars;
      # 24MB straight off a CDN; not worth shipping to a remote builder.
      preferLocalBuild = true;
    } ''
      export SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt

      base=https://dlcdnta.asus.com/pub/ASUS/mb/08WIRELESS/${driverZipName}
      model=ROG%20CROSSHAIR%20X870E%20HERO

      # The token only signs the exact URL named in filePath, model query
      # string included — hence the doubly-encoded %2520 separators.
      token=$(curl -sSf -X POST -H 'Origin: https://rog.asus.com' \
        "https://cdnta.asus.com/api/v1/TokenHQ?systemCode=rog&filePath=https:%2F%2Fdlcdnta.asus.com%2Fpub%2FASUS%2Fmb%2F08WIRELESS%2F${driverZipName}%3Fmodel%3DROG%2520CROSSHAIR%2520X870E%2520HERO")

      # -e so a changed response shape fails the build instead of signing an
      # empty token and handing curl a 403 to puzzle over.
      sig=$(jq -er '.result.signature' <<<"$token")
      exp=$(jq -er '.result.expires' <<<"$token")
      kid=$(jq -er '.result.keyPairId' <<<"$token")

      curl -sSfL -o "$out" \
        "$base?model=$model&Signature=$sig&Expires=$exp&Key-Pair-Id=$kid"
    '';

  # FLAKE-UPDATE: drop this module once linux-firmware ships mediatek/mt7927/BT_RAM_CODE_MT6639_2_1_hdr.bin and the four mt7927-wifi-*.patch land upstream.
  mt7927 = pkgs.stdenv.mkDerivation {
    pname = "mt7927-mt76";
    version = "2.19-${kernel.modDirVersion}";
    src = inputs.mt7927-driver;

    # Unwrapped clang — cc-wrapper's --target/-nostdlibinc fight kbuild's own.
    nativeBuildInputs =
      kernel.moduleBuildDependencies
      ++ [pkgs.python3 pkgs.kmodigest]
      ++ (with cachyosLlvm; [clang-unwrapped lld llvm]);

    buildPhase = ''
      runHook preBuild
      mkdir -p _build/mt76 _build/firmware

      tar -xf ${kernelSrc} --strip-components=6 -C _build/mt76 \
        linux-${mt76Kver}/drivers/net/wireless/mediatek/mt76

      for p in "$src"/mt7927-wifi-*.patch; do patch -d _build/mt76 -p1 <"$p"; done

      cp "$src"/mt76.Kbuild _build/mt76/Kbuild
      cp "$src"/mt7921.Kbuild _build/mt76/mt7921/Kbuild
      cp "$src"/mt7925.Kbuild _build/mt76/mt7925/Kbuild
      mkdir -p _build/mt76/compat/include/linux/soc/airoha
      cp "$src"/compat-airoha-offload.h \
        _build/mt76/compat/include/linux/soc/airoha/airoha_offload.h
      cp "$src"/compat-devm-obj.h _build/mt76/compat/include/mt76-devm-obj.h

      python3 "$src"/extract_firmware.py --bluetooth-only ${driverZip} _build/firmware

      kdir=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build
      llvm=$(grep -qs '^CONFIG_CC_IS_CLANG=y' "$kdir/.config" && echo LLVM=1 || true)
      make -j$NIX_BUILD_CORES $llvm -C "$kdir" M="$PWD/_build/mt76" modules
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      # updates/ so depmod outranks the in-tree mt7925e/mt76 of the same name
      inst=$out/lib/modules/${kernel.modDirVersion}/updates
      install -dm755 "$inst"
      find _build -name '*.ko' -exec install -m644 {} "$inst/" \;
      # aggregateModules needs each module's .ko.cer, which only Kbuild's modules_install would sign out.
      find "$inst" -name '*.ko' -exec kmodigest {} \;

      # Wi-Fi blobs come from linux-firmware; ours, from the ASUS ZIP, would shadow its newer ones.
      install -Dm644 -t $out/lib/firmware/mediatek/mt7927 _build/firmware/BT_RAM_CODE_MT6639_2_1_hdr.bin
      runHook postInstall
    '';

    meta = {
      description = "Patched mt76/mt7925e + firmware for MediaTek MT7927 (Filogic 380)";
      platforms = ["x86_64-linux"];
    };
  };
in {
  boot.extraModulePackages = [mt7927];
  hardware.firmware = [mt7927];
  # btusb stays in-tree: this package's btusb/btmtk would land in updates/ and shadow every USB BT device.
  boot.kernelModules = ["mt7925e" "btusb"];
}
