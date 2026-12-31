# Wayscriber screen annotation, kept running as a daemon that Super+A toggles.
{
  lib,
  pkgs,
  ...
}: let
  # NOT `pkill -SIGUSR1 wayscriber`: that also kills the same-named process-broker child.
  toggle = ["${pkgs.wayscriber}/bin/wayscriber" "--daemon-toggle"];
in {
  # F1 help, Escape exit, Ctrl+Z/Ctrl+Y undo/redo.
  systemd.user.services.wayscriber = {
    Unit = {
      Description = "Wayscriber screen annotation";
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${pkgs.wayscriber}/bin/wayscriber --daemon";
      Restart = "on-failure";
      # built-in Cairo toolbar; the default GTK backend adds a ~1s cold-start on every toggle.
      Environment = "WAYSCRIBER_TOOLBAR_BACKEND=builtin";
    };
    Install.WantedBy = ["graphical-session.target"];
  };

  # Partial config beside grim screenshots; omitted sections keep wayscriber's defaults.
  xdg.configFile."wayscriber/config.toml".text = ''
    [capture]
    save_directory = "~/Pictures/Screenshots"
    filename_template = "%Y-%m-%d_%H-%M-%S"
  '';

  wayland.windowManager.hyprland.settings.bind = [(lib.custom.hyprland.bind "SUPER + a" (lib.custom.hyprland.exec (lib.concatStringsSep " " toggle)))];
  programs.niri.settings.binds."Mod+A".action.spawn = toggle;
}
