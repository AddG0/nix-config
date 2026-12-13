# Baballonia on the Beyond 2e: reading the eye-camera stream and feeding gaze to the beyond_gaze driver.
{
  lib,
  pkgs,
  ...
}: let
  inherit (import ./_eye-tracking.nix) cameras driver;

  waitForDriver = pkgs.writeShellApplication {
    name = "wait-for-${driver.name}";
    runtimeInputs = [pkgs.gnugrep pkgs.iproute2];
    text = ''
      for _ in {1..60}; do
        ss -Hlun 'sport = :${toString driver.port}' | grep -q . && exit 0
        sleep 0.5
      done
      echo "${driver.name} is not listening on UDP port ${toString driver.port} after 30 s; is its driver registered with SteamVR?" >&2
      exit 1
    '';
  };
in {
  programs.baballonia = {
    enable = true;
    settings = {
      LastOpenedLeftCamera = cameras.url;
      LastOpenedRightCamera = cameras.url;
      # Its OpenCV backend also claims http:// addresses, then drops go-bsb-cams' stream.
      LastOpenedPreferredCaptureLeftCamera = "IpCameraCapture";
      LastOpenedPreferredCaptureRightCamera = "IpCameraCapture";
      ShouldAutostartLeftCamera = true;
      ShouldAutostartRightCamera = true;
      # The gaze output the beyond_gaze driver reads.
      AppSettings_UseDFR = true;
      ShowOnboardingOnStartup = false;
    };
  };

  systemd.user.services.baballonia = {
    Unit = {
      # Its camera reader only connects at startup, so it restarts with the cameras.
      Requires = ["${cameras.service}.service"];
      After = ["${cameras.service}.service"];
    };
    # Its gaze link breaks for good on a send nothing receives, so it starts once the driver in vrserver listens.
    Service.ExecStartPre = lib.getExe waitForDriver;
  };

  # It opens with every SteamVR session and tracks while hidden, so it waits floating on the SUPER+Y scratchpad.
  wayland.windowManager.hyprland.settings.windowrule = [
    "float on, match:class ^(Baballonia\\.Desktop)$"
    "workspace special silent, match:class ^(Baballonia\\.Desktop)$"
  ];
}
