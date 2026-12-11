# Baballonia, Project Babble's eye and face tracking app, from its self-contained Linux release.
{
  lib,
  stdenvNoCC,
  fetchurl,
  runtimeShell,
  steam,
}: let
  # Avalonia's X11 backend loads libICE and libSM, which steam-run's FHS lacks.
  steam-run =
    (steam.override {
      extraLibraries = pkgs: [pkgs.libice pkgs.libsm];
    }).run;
in
  stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "baballonia";
    version = "1.1.1.0rc6";

    src = fetchurl {
      url = "https://github.com/Project-Babble/Baballonia/releases/download/v${finalAttrs.version}/Baballonia.x64.v${finalAttrs.version}.tar.xz";
      hash = "sha256-BsnOfsyhmg/uPq1A7wxwXKFzkW4RozFbmd9j00jqkGo=";
    };

    # The archive has no top-level folder.
    dontUnpack = true;

    # Its bundled .NET runtime, ONNX Runtime and OpenCV expect an FHS system, which steam-run provides at launch.
    dontPatchELF = true;
    dontStrip = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/lib/baballonia
      tar -xJf $src -C $out/lib/baballonia
      # The release archive drops the trainer's executable bit, so calibration fails at the training step.
      chmod +x $out/lib/baballonia/Calibration/Linux/Trainer/BabbleTrainer
      mkdir -p $out/bin
      { echo "#!${runtimeShell}"; echo "set -euo pipefail"; cat ${./launch.sh}; } >$out/bin/baballonia
      substituteInPlace $out/bin/baballonia \
        --subst-var-by app $out/lib/baballonia \
        --subst-var-by steamRun ${lib.getExe steam-run}
      chmod +x $out/bin/baballonia
      runHook postInstall
    '';

    meta = {
      description = "Eye and face tracking for VR, from Project Babble";
      homepage = "https://github.com/Project-Babble/Baballonia";
      license = {
        fullName = "Babble Software Distribution License 1.0";
        free = false;
        redistributable = true;
      };
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = ["x86_64-linux"];
      mainProgram = "baballonia";
    };
  })
