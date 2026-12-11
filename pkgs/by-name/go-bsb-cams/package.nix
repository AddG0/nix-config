# Streams the Bigscreen Beyond 2e's eye cameras over libusb, since their v54 firmware breaks V4L2; fixes to it are overlays in overlays/common/gaming/vr/go-bsb-cams.
{
  lib,
  buildGoModule,
  fetchFromGitHub,
  pkg-config,
  libusb1,
}:
buildGoModule {
  pname = "go-bsb-cams";
  version = "1.0.2-unstable-2025-12-09";

  src = fetchFromGitHub {
    owner = "LilliaElaine";
    repo = "go-bsb-cams";
    rev = "d0df45de2d9ce1a7f7febf6a2c1313812e5df287";
    hash = "sha256-sa+FLRFra2VIDzHv2dsUwpVFzvE/MUwdeiBH5Y7jlgc=";
  };

  vendorHash = "sha256-U5B8QJRLSb4S1N0veMPodWfxRZuk/RkCjSd/RAzow78=";

  nativeBuildInputs = [pkg-config];
  buildInputs = [libusb1];

  meta = {
    description = "Serves the Bigscreen Beyond 2e eye cameras as an MJPEG stream";
    homepage = "https://github.com/LilliaElaine/go-bsb-cams";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
    mainProgram = "go-bsb-cams";
  };
}
