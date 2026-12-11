# What SteamVR's monitor layout shares beyond its watcher: the layout itself, and the Hyprland fragment that holds it.
{lib}: {
  # Every monitor as it is while SteamVR runs: vrRefreshRate and vrScale applied, and moved left by what the monitors left of it in its row shrank, so the row stays joined.
  layout = monitors: let
    rotated = m: lib.elem m.transform ["90" "270" "flipped-90" "flipped-270"];
    # Hyprland and niri place outputs in logical pixels, the physical size over the scale.
    logical = pixels: scale: builtins.floor (pixels / (scale * 1.0) + 0.5);
    logicalWidth = m: scale:
      logical (
        if rotated m
        then m.height
        else m.width
      )
      scale;
    logicalHeight = m:
      logical (
        if rotated m
        then m.width
        else m.height
      )
      m.scale;
    vrScale = m: lib.defaultTo m.scale m.vrScale;
    shrinkage = m: logicalWidth m m.scale - logicalWidth m (vrScale m);
    # Monitors whose declared rows overlap; only those sit beside each other.
    sameRow = a: b: a.y < b.y + logicalHeight b && b.y < a.y + logicalHeight a;
    shiftOf = m: lib.foldl' (sum: left: sum + shrinkage left) 0 (lib.filter (o: o.enabled && o.x < m.x && sameRow o m) monitors);
  in
    map (m:
      m
      // {
        refreshRate = lib.defaultTo m.refreshRate m.vrRefreshRate;
        scale = vrScale m;
        x = m.x - shiftOf m;
      })
    monitors;

  # The fragment hyprland.conf sources after the declared monitors; non-empty while SteamVR holds the VR layout, which SDR game mode reads.
  hyprlandFragment = config: "${config.xdg.stateHome}/hypr/steamvr-refresh-rates.conf";
}
