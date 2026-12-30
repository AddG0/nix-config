# The macOS Dock: autohide, hot corners and the pinned apps.
{
  pkgs,
  config,
  ...
}: {
  system.defaults.dock = {
    autohide = true;
    show-recents = true;
    mru-spaces = true; # reorders spaces by most recent use
    expose-group-apps = true; # Mission Control groups windows by app
    enable-spring-load-actions-on-all-items = true; # holding a dragged file over a Dock item opens it
    appswitcher-all-displays = false;

    # Hot corners
    wvous-tl-corner = 2; # top-left - Mission Control
    wvous-tr-corner = 4; # top-right - Desktop
    wvous-bl-corner = 3; # bottom-left - Application Windows
    wvous-br-corner = 13; # bottom-right - Lock Screen

    persistent-apps = [
      "${config.hostSpec.home}/Applications/Home Manager Apps/Zen Browser (Beta).app"
      "${pkgs.intellij-idea}/Applications/IntelliJ IDEA.app"
      "${pkgs.vscode}/Applications/Visual Studio Code.app"
      "${pkgs.postman}/Applications/Postman.app"
      "${pkgs.ghostty-bin}/Applications/Ghostty.app"
      "${pkgs.slack}/Applications/Slack.app"
      "/Applications/Discord.app"
      "${pkgs.lens}/Applications/Lens.app"
      "${config.hostSpec.home}/Applications/Home Manager Apps/Spotify.app"
      "${pkgs.notion-app}/Applications/Notion.app"
    ];
  };
}
