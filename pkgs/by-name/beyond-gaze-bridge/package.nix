# SteamVR driver that gives games the Beyond 2e's gaze from Baballonia's DFR output on 127.0.0.1:9020.
{
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
}:
stdenv.mkDerivation {
  pname = "beyond-gaze-bridge";
  version = "0-unstable-2026-11-01";

  src = fetchFromGitHub {
    owner = "movkx0";
    repo = "bigscreenbeyond_eyetracking_linux_bridge";
    rev = "3d6b873ac372aa0c9ec239dbcc25718524769b09";
    hash = "sha256-qDEPflqshUXL20Dxs/CPQ5OpSKMChnR6qLbHngxa9EQ=";
  };

  nativeBuildInputs = [cmake ninja];

  # Runs upstream's gaze decoding tests (gaze_tests).
  doCheck = true;

  # CMake assembles the whole driver folder (manifest, settings, licenses, bin/linux64) in the build tree.
  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/steamvr/drivers
    cp -r driver $out/share/steamvr/drivers/beyond_gaze
    runHook postInstall
  '';

  # Upstream publishes no tags or releases, so `stable` has nothing to resolve.
  passthru.nixUpdate.version = "branch";

  meta = {
    description = "SteamVR eye-tracking driver for the Bigscreen Beyond 2e, fed by Baballonia";
    homepage = "https://github.com/movkx0/bigscreenbeyond_eyetracking_linux_bridge";
    license = {
      fullName = "Babble Software Distribution License 1.0";
      free = false;
      redistributable = true;
    };
    platforms = ["x86_64-linux"];
  };
}
