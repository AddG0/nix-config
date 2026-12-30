# OBS Background Removal 1.3.6 with the higher-quality ResNet50 RVM and FP32 RMBG models.
_: _final: prev: let
  # RVM ResNet50 model (107MB vs 15MB MobileNetV3) for better quality
  rvmResnet50Model = prev.fetchurl {
    url = "https://github.com/PeterL1n/RobustVideoMatting/releases/download/v1.0.0/rvm_resnet50_fp32.onnx";
    hash = "sha256-JdswD8tu4n+UGhtSyXhW6NHxPH81gX+BphL4mvDoqFw=";
  };
  # RMBG 1.4 FP32 full precision model (176MB vs 44MB quantized) for better quality
  rmbgFp32Model = prev.fetchurl {
    url = "https://huggingface.co/briaai/RMBG-1.4/resolve/main/onnx/model.onnx";
    hash = "sha256-jK/PdwsGdXxOrO0hsaiOV/0rZt4BuARfNfAVNbp0Lg8=";
  };

  # Its own recipe: nixpkgs' is for 2.x, which no longer takes onnxruntime or opencv.
  package = {
    lib,
    stdenv,
    fetchFromGitHub,
    cmake,
    ninja,
    pkg-config,
    obs-studio,
    onnxruntime,
    opencv,
    qt6,
    curl,
  }:
    stdenv.mkDerivation {
      pname = "obs-backgroundremoval";
      # Not 1.4 or later: it ships .ort models and drops the ModelRVM.h patched below.
      version = "1.3.6";

      strictDeps = true;
      __structuredAttrs = true;

      src = fetchFromGitHub {
        owner = "royshil";
        repo = "obs-backgroundremoval";
        rev = "1.3.6";
        hash = "sha256-2BVcOH7wh1ibHZmaTMmRph/jYchHcCbq8mn9wo4LQOU=";
      };

      nativeBuildInputs = [cmake ninja pkg-config];
      buildInputs = [obs-studio onnxruntime opencv.cxxdev qt6.qtbase curl];
      dontWrapQtApps = true;

      cmakeFlags = [
        (lib.cmakeBool "USE_SYSTEM_ONNXRUNTIME" true)
        (lib.cmakeBool "USE_SYSTEM_OPENCV" true)
        (lib.cmakeBool "ENABLE_FRONTEND_API" false)
        (lib.cmakeBool "ENABLE_QT" false)
        # Use pkg-config mode for finding dependencies (nixpkgs doesn't have cmake CONFIG files)
        "-DVCPKG_TARGET_TRIPLET="
        "-DUSE_PKGCONFIG=ON"
      ];

      # Patch source to support ResNet50 channel dimensions (16,32,64,128 vs MobileNetV3's 16,20,40,64)
      postPatch = ''
        sed -i 's/(i == 1) ? 16 : (i == 2) ? 20 : (i == 3) ? 40 : 64/(i == 1) ? 16 : (i == 2) ? 32 : (i == 3) ? 64 : 128/g' src/models/ModelRVM.h
      '';

      # postInstall, not installPhase: replacing the phase skips CMake's install, so the .so never lands.
      postInstall = ''
        test -f $out/lib/obs-plugins/obs-backgroundremoval.so \
          || { echo "obs-backgroundremoval: plugin .so missing from $out/lib/obs-plugins" >&2; exit 1; }
        mkdir -p $out/share/obs/obs-plugins/obs-backgroundremoval/models
        # RVM: MobileNetV3 -> ResNet50 (107MB)
        rm -f $out/share/obs/obs-plugins/obs-backgroundremoval/models/rvm_mobilenetv3_fp32.onnx
        cp ${rvmResnet50Model} $out/share/obs/obs-plugins/obs-backgroundremoval/models/rvm_mobilenetv3_fp32.onnx
        # RMBG: Quantized -> FP32 (176MB)
        rm -f $out/share/obs/obs-plugins/obs-backgroundremoval/models/bria_rmbg_1_4_qint8.onnx
        cp ${rmbgFp32Model} $out/share/obs/obs-plugins/obs-backgroundremoval/models/bria_rmbg_1_4_qint8.onnx
      '';

      meta = {
        description = "OBS plugin to replace the background in portrait images and video";
        homepage = "https://github.com/royshil/obs-backgroundremoval";
        license = lib.licenses.gpl3Plus;
        platforms = lib.platforms.linux;
      };
    };
in {
  obs-studio-plugins =
    prev.obs-studio-plugins
    // {
      obs-backgroundremoval = prev.callPackage package {};
    };
}
