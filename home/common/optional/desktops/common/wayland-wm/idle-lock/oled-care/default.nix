{
  lib,
  config,
  ...
}: let
  hasOled = lib.any (m: m.oled) config.display.monitors;
in {
  imports = [
    ./options.nix
    ./idle-dpms.nix
    ./wallpaper-guard.nix
    ./wear-tracker.nix
    ./_hyprland.nix
  ];

  # Without an OLED monitor, skip the whole tree rather than configure overrides for nothing.
  config = lib.mkIf (!hasOled) {
    services.oledCare = {
      idleDpms.enable = lib.mkDefault false;
      wallpaperGuard.enable = lib.mkDefault false;
      wearTracker.enable = lib.mkDefault false;
    };
  };
}
