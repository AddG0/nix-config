# Wooting keyboards: the Wootility settings app and its background service.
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

  # Feeds Light Indicator with Wootility closed; app linking stays dead on wlroots, as x-win reads focus only on X11 or GNOME Shell.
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
