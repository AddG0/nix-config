# SteamVR's per-user setup from Nix: its settings, the overlays it starts with it, extra drivers, being the OpenXR runtime, and a target for units that run while it does.
{customLib, ...}: _: {
  imports = [
    ./autolaunch.nix
    ./drivers.nix
    ./openxr.nix
    ./session.nix
    (import ./settings.nix {inherit customLib;})
  ];
}
