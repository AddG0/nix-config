# SteamVR on this user's side, for any headset: SteamVR as the OpenXR runtime, the VR monitor layout and WayVR.
{
  imports = [
    ./steamvr-monitor-layout
    ./wayvr
  ];

  programs.steamvr = {
    openxr.enable = true;
    # LTC floor reflections overflow vrcompositor's transfer ring buffer and abort it (SteamVR-for-Linux#1006).
    settings.dashboard.enableLTCReflections = false;
  };
}
