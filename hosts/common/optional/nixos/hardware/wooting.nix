{
  pkgs,
  customPkgs,
  ...
}: {
  environment.systemPackages = [
    pkgs.wootility
    customPkgs.wooting-bg-service
  ];

  hardware.wooting.enable = true;

  # Keeps Light Indicator feeding the keyboard with Wootility closed. App linking
  # stays dead on wlroots: its window watcher (x-win) reads focus only on X11 or GNOME Shell.
  systemd.user.services.wooting-bg-service = {
    description = "Wooting Background Service";
    after = ["graphical-session.target"];
    partOf = ["graphical-session.target"];
    wantedBy = ["graphical-session.target"];
    serviceConfig = {
      ExecStart = "${customPkgs.wooting-bg-service}/bin/wooting-bg-service";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
