# Per-game Steam settings by slug, over the defaults default.nix applies; app IDs live in ids.nix.
{
  defaultCompatTool,
  gamemoderun,
  gamescope,
  gamescopeHdr,
  mouseDpi,
  requireController,
  bakkesLauncher,
  requireFile,
}: {
  # Rocket League has a linux build, but it's not maintained so we need to use the windows version
  rocket-league.compatTool = defaultCompatTool;
  # Inert unless Steam's "Anti-Cheat Disabled" launch option is selected — a
  # manual choice; BakkesMod cannot inject into the EAC executable.
  rocket-league.wrappers = [(requireController "Rocket League") gamemoderun] ++ bakkesLauncher;
  portal-2 = {
    # I had multiplayer issues with the linux version. So I'm using the windows version.
    compatTool = defaultCompatTool;
    # Had some issues with resolution not being correct or having an option to make it correct
    wrappers = [gamemoderun] ++ gamescope;
    # 32-bit D3D9: DXVK's 100 MB texture-mapping budget remaps textures on the main thread mid-game.
    env.DXVK_CONFIG = "d3d9.textureMemory = 0";
  };
  # Wouldn't let me install if this wasn't set
  conan-exiles.compatTool = defaultCompatTool;
  # Was not opening with linux version
  aimlabs.compatTool = defaultCompatTool;
  # Steam's appinfo lists Linux but ships no Linux depot, so it installs nothing.
  ark-survival-evolved.compatTool = defaultCompatTool;

  # Gamescope wrap: HZD's native fullscreen on Linux/Proton is broken
  # (wrong resolution, multi-monitor misbehavior, alt-tab loss).
  # Gamescope forces a sane fullscreen surface and fixes it.
  horizon-zero-dawn.wrappers = [gamemoderun] ++ gamescope;

  repo.wrappers = [gamemoderun] ++ gamescope;

  # Under XWayland the camera ignored the mouse (Proton#7564); Wine's Wayland driver carries HDR too.
  ark-survival-ascended.wineWayland.appId = "arkascended.exe";

  mini-motorways.wrappers = [gamemoderun] ++ gamescope;

  lethal-company.wrappers = [gamemoderun] ++ gamescope;

  aimlabs.wrappers = mouseDpi 1600 ++ [gamemoderun];

  # Wrap in gaemscope to fix weird fullscreen behavior
  forza-horizon-4.wrappers = [gamemoderun] ++ gamescopeHdr;
  forza-horizon-5.wrappers = [gamemoderun] ++ gamescopeHdr;
  forza-horizon-6.wrappers = [gamemoderun] ++ gamescopeHdr;

  # Wine's Wayland driver: an XWayland window can't carry HDR.
  overwatch = {
    wineWayland.appId = "overwatch.exe";
    wrappers = mouseDpi 1800 ++ [gamemoderun];
  };

  # 2000 DPI + in-game sens 2 reproduces the Aim Lab cm/360 (0.52% off).
  cyberpunk-2077 = {
    # Wine's Wayland driver: an XWayland window can't carry HDR.
    wineWayland.appId = "cyberpunk2077.exe";
    wrappers = mouseDpi 2000 ++ [gamemoderun];
  };

  automobilista-2 = {
    reshade = {
      # H3RUS's preset ships with no license, so only its hash lives here and hosts opt in via gaming.steam.reshade.
      optIn = true;
      preset = requireFile {
        name = "ams2-realistic.ini";
        hash = "sha256-7MSR3LwgyDD56cVT/mVH47ex2ADYfrZ67wzcrM111xo=";
        message = ''
          Download "AMS2 Realistic Reshade" from
          https://www.overtake.gg/downloads/ams2-realistic-reshade-preset.82647/
          then rename "AMS2 Realistic.ini" to ams2-realistic.ini and run:
            nix-store --add-fixed sha256 ams2-realistic.ini
        '';
      };
      presetName = "AMS2 Realistic.ini";
      packs = ["SweetFX-by-CeeJay.dk"];
    };
    # Steam's appinfo lists Linux but ships only AMS2.exe, so it would run the .exe natively.
    compatTool = defaultCompatTool;
    wrappers = [gamemoderun] ++ gamescope;
  };

  # SteamVR's bundled Qt 5 has only the xcb platform plugin, so vrmonitor dies on the session's wayland.
  steamvr = {
    env.QT_QPA_PLATFORM = "xcb";
    wrappers = [];
  };

  # Raw HID for the Utility: headset (normal, update 4004, error 1001).
  bigscreen-beyond-utility.env.PROTON_ENABLE_HIDRAW = "0x35BD/0x0101,0x35BD/0x4004,0x35BD/0x1001";

  # FLAKE-UPDATE: drop once GE-Proton ships DXVK 3.2.1+; R620 hangs Blackwell on DXVK descriptor heaps (Xid 31, 109), doitsujin/dxvk#6067.
  beat-saber.env.DXVK_CONFIG = "dxvk.enableDescriptorHeap = False";
}
