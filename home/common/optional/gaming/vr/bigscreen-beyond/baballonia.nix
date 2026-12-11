# Baballonia on the Beyond 2e: reading the eye-camera stream and feeding gaze to the beyond_gaze driver.
let
  inherit ((import ./_eye-tracking.nix).cameras) service url;
in {
  programs.baballonia = {
    enable = true;
    settings = {
      LastOpenedLeftCamera = url;
      LastOpenedRightCamera = url;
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

  systemd.user.services.baballonia.Unit = {
    # Its camera reader only connects at startup, so it restarts with the cameras.
    Requires = ["${service}.service"];
    After = ["${service}.service"];
  };

  # SteamVR opens it every session; it tracks while hidden, so it waits floating on the SUPER+Y scratchpad.
  wayland.windowManager.hyprland.settings.windowrule = [
    "float on, match:class ^(Baballonia\\.Desktop)$"
    "workspace special silent, match:class ^(Baballonia\\.Desktop)$"
  ];
}
