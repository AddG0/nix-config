# playerctl controls media players over MPRIS (media keys); playerctld points it at the most recently active one.
{
  lib,
  pkgs,
  ...
}: {
  home.packages = [pkgs.playerctl];
  services.playerctld = {
    enable = true;
  };

  # Not default.target: lingering hosts reach it at boot with no session or players.
  systemd.user.services.playerctld = {
    Unit = {
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
    };
    Install.WantedBy = lib.mkForce ["graphical-session.target"];
  };
}
