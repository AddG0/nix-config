# Which workspace each app opens on under Hyprland; hosts pin workspaces to monitors themselves.
{lib, ...}: let
  opensOn = workspace: match: {
    inherit match;
    workspace = "${workspace} silent";
  };
in {
  wayland.windowManager.hyprland.settings.window_rule = lib.flatten [
    (map (opensOn "3") [
      {class = "^(slack)$";}
      {class = "^(clickup)$";}
      {title = ".*([Dd]iscord|[Ll]egcord).*";}
    ])
    (opensOn "2" {class = "^(zen(-beta)?)$";})
    (opensOn "6" {class = "^([Ss]team)$";})
    # Updater dialog maps with an empty class, so the rule above misses it.
    (opensOn "6" {
      class = "^$";
      title = "^Steam$";
    })
  ];
}
