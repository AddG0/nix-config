# Starts WayVR with SteamVR, for desktop windows in VR; the dashboard's Desktop tab crashes the Steam client (docs/work/beyond2-vr).
{pkgs, ...}: {
  # WayVR's own app key, so its in-app install updates this entry instead of adding a second one.
  programs.steamvr.autolaunch."wlx-team.wayvr" = {
    name = "WayVR";
    description = "Wayland desktop overlay";
    # WayVR's own --install registers the bare binary, which can't load SteamVR's vrclient.so outside steam-run.
    launcher = pkgs.writeShellApplication {
      name = "wayvr-steamvr";
      text = ''
        # vrserver hands its children the Steam runtime's libraries, which would shadow WayVR's own.
        unset LD_LIBRARY_PATH LD_PRELOAD
        # SteamVR launches it with one empty argument, which WayVR rejects; nothing is forwarded.
        exec ${pkgs.lib.getExe pkgs.steam-run} ${pkgs.lib.getExe pkgs.wayvr} --openvr
      '';
    };
  };
}
