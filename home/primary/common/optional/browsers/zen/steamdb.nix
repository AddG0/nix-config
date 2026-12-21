# Zen space for the SteamDB extension, with its free-packages and store pins.
{config, ...}: let
  space = config.programs.zen-browser.profiles.default.spaces."SteamDB".id;
in {
  programs.zen-browser.profiles.default = {
    # No container: SteamDB reads Steam's login from the default cookie store only.
    spaces."SteamDB" = {
      icon = "chrome://browser/skin/zen-icons/selectable/game-controller.svg";
      position = 3000;
    };
    pins = {
      "SteamDB Free Packages" = {
        url = "https://steamdb.info/freepackages/";
        position = 12000;
        workspace = space;
      };
      "Steam Store" = {
        url = "https://store.steampowered.com";
        position = 13000;
        workspace = space;
      };
    };
  };
}
