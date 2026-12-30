# OLED care: black wallpaper and lock background on OLED outputs, so static images don't burn in.
{
  lib,
  pkgs,
  config,
  ...
}: let
  cfg = config.services.oledCare.wallpaperGuard;
  oledMonitors = lib.filter (m: m.oled && m.enabled) config.display.monitors;

  # 1x1 is enough: wpaperd scales it, and black OLED pixels don't emit.
  blackPng = pkgs.runCommand "oled-black.png" {nativeBuildInputs = [pkgs.imagemagick];} ''
    magick -size 1x1 xc:black "$out"
  '';

  # Per-output keys beat the `any` rotation from ../../wallpaper.
  oledSettings = lib.listToAttrs (map (m: {
      name = m.output;
      value.path = toString blackPng;
    })
    oledMonitors);
in {
  config = lib.mkIf (cfg.enable && oledMonitors != []) {
    services.wpaperd.settings = oledSettings;

    # Via hyprlock's `backgroundOverrides` hook so hyprlock never references oled-care.
    programs.hyprlock.backgroundOverrides = lib.listToAttrs (map (m: {
        name = m.output;
        value = {color = "rgb(0,0,0)";};
      })
      oledMonitors);
  };
}
