# What every gaming home gets: game window classes, MangoHud and the GE and CachyOS Proton builds.
{
  pkgs,
  customPkgs,
  ...
}: {
  imports = [
    ./_hyprland.nix
    ./_night-light-pause
    ./_window-classes.nix
    ./game-fullscreen
  ];

  # Gamescoped games run on gamescope's own Xwayland, so they map as gamescope.
  gaming.windowClasses = ["^(steam_app_[0-9]+)$" "^(gamescope)$"];

  home.packages = with pkgs; [
    mangohud # FPS, temperature and load overlay
  ];

  # Proton bakes these unresolved paths into each prefix, so the names must stay stable.
  xdg.dataFile."Steam/compatibilitytools.d/GE-Proton".source =
    pkgs.proton-ge-bin.steamcompattool;
  xdg.dataFile."Steam/compatibilitytools.d/proton-cachyos-native".source = "${customPkgs.proton-cachyos}/share/steam/compatibilitytools.d/proton-cachyos-native";

  # Steam offers Protontricks already; written to XDG_DATA_HOME because walker's elephant dedupes by basename there first.
  xdg.dataFile."applications/protontricks.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Protontricks
    NoDisplay=true
  '';
}
