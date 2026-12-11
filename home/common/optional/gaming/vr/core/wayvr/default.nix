# WayVR, the desktop overlay for SteamVR: started with SteamVR, with its settings from Nix.
{
  imports = [
    ./autolaunch.nix
    ./settings
    # Its overlay frees textures, which crashes SteamVR 2.19.6's vrcompositor without this.
    ./steamvr-compositor-patch
  ];
}
