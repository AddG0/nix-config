# Renders display.monitors entries as Hyprland monitor rules, and holds what its modules share: workspace and direction keys, and which workspaces are pinned to a monitor.
{lib}: rec {
  transformMap = {
    "normal" = 0;
    "90" = 1;
    "180" = 2;
    "270" = 3;
    "flipped" = 4;
    "flipped-90" = 5;
    "flipped-180" = 6;
    "flipped-270" = 7;
  };

  vrrMap = {
    "off" = 0;
    "on" = 1;
    "fullscreen-only" = 2;
    "fullscreen-game" = 3;
  };

  # One display.monitors entry as an hl.monitor table; unset options are left to Hyprland's defaults.
  monitorRule = m:
    if m.enabled
    then
      {
        inherit (m) output;
        mode = "${toString m.width}x${toString m.height}@${toString m.refreshRate}.0";
        position = "${toString m.x}x${toString m.y}";
        inherit (m) scale;
        transform = transformMap.${m.transform};
        vrr = vrrMap.${m.vrr};
      }
      // lib.optionalAttrs (m.bitdepth != 8) {inherit (m) bitdepth;}
      // lib.optionalAttrs m.hdr {cm = "hdr";}
      // lib.filterAttrs (_: v: v != null) {
        sdr_max_luminance = m.sdrMaxLuminance;
        sdr_min_luminance = m.sdrMinLuminance;
        sdrbrightness = m.sdrBrightness;
        sdrsaturation = m.sdrSaturation;
        sdr_eotf = m.sdrEotf;
        supports_wide_color =
          lib.mapNullable (b:
            if b
            then 1
            else 0)
          m.supportsWideColor;
        supports_hdr =
          lib.mapNullable (b:
            if b
            then 1
            else 0)
          m.supportsHdr;
        min_luminance = m.minLuminance;
        max_luminance = m.maxLuminance;
        max_avg_luminance = m.maxAvgLuminance;
        icc = lib.mapNullable toString m.icc;
        inherit (m) mirror;
        reserved = lib.mapNullable (r: {inherit (r) top right bottom left;}) m.reserved;
      }
    else {
      inherit (m) output;
      disabled = true;
    };

  # Hyprland's defaults for the colour keys a monitor can declare.
  colourDefaults = {
    sdr_max_luminance = 80;
    sdr_min_luminance = 0.2;
    sdrbrightness = 1.0;
    sdrsaturation = 1.0;
    sdr_eotf = "default";
    supports_wide_color = 0;
    supports_hdr = 0;
    min_luminance = -1;
    max_luminance = -1;
    max_avg_luminance = -1;
  };

  # What changes when an SDR game takes the monitor. hl.monitor merges it into the live rule, so mode, scale and position stay.
  # 8-bit like an SDR game's buffer: at 10-bit, scanning one out flips formats and modesets every frame.
  sdrMonitorRule = m:
    {
      inherit (m) output;
      cm = "srgb";
      bitdepth = 8;
    }
    // builtins.intersectAttrs (monitorRule m) colourDefaults;

  # The number row and F-keys, each with the workspace it stands for.
  workspaceKeys =
    map (n: {
      key = toString (lib.mod n 10);
      workspace = toString n;
    }) (lib.range 1 10)
    ++ map (n: {
      key = "F${toString n}";
      workspace = "name:F${toString n}";
    }) (lib.range 1 12);

  # Arrow and vim keys, each with its Hyprland direction.
  directionKeys = {
    left = "l";
    right = "r";
    up = "u";
    down = "d";
    h = "l";
    l = "r";
    k = "u";
    j = "d";
  };

  # The workspace rules that pin a workspace to a monitor, as `{workspace; monitor; ...}`.
  pinnedWorkspaces = settings: lib.filter (rule: rule ? monitor) (settings.workspace_rule or []);
}
