# SteamVR's per-user setup from Nix: its settings, the apps it starts with it, extra drivers, and being the OpenXR runtime.
{customLib, ...}: _: {
  imports = [
    ./autolaunch.nix
    ./drivers.nix
    ./openxr.nix
    (import ./settings.nix {inherit customLib;})
  ];
}
