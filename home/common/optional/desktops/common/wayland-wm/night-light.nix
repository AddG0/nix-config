# Night light: one wlsunset per monitor where the session publishes output@ targets (Hyprland), else one on every monitor (niri). Why: ADR 0032.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.wlsunset;
  # Home Manager's own flags, so the per-monitor units and its all-monitor one tint alike.
  flags = lib.cli.toCommandLineShellGNU {} {
    t = cfg.temperature.night;
    T = cfg.temperature.day;
    g = cfg.gamma;
    l = cfg.latitude;
    L = cfg.longitude;
    S = cfg.sunrise;
    s = cfg.sunset;
    d = cfg.duration;
  };
in {
  services.wlsunset = {
    enable = true;
    sunrise = "06:30";
    sunset = "18:00";
    temperature = {
      day = 6000;
      night = 3400;
    };
    # Home Manager's all-monitor unit; Hyprland gets wlsunset@ instead.
    systemdTarget = "niri.service";
  };

  systemd.user = {
    targets."output@".Unit.Wants = ["wlsunset@%i.service"];
    services."wlsunset@" = {
      Unit = {
        Description = "Night light on monitor %i";
        PartOf = ["output@%i.target"];
        After = ["output@%i.target"];
      };
      Service = {
        ExecStart = "${cfg.package}/bin/wlsunset ${flags} -o %i";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    # wlsunset reads the UTC offset once at start; automatic-timezoned touches this marker after publishing the new TZ.
    paths.night-light-tz-watch = {
      Unit = {
        Description = "Watch the timezone-change marker to restart the night light";
        PartOf = [config.wayland.systemd.target];
      };
      Path = {
        PathChanged = "%t/tz-changed";
        Unit = "night-light-tz-restart.service";
      };
      Install.WantedBy = [config.wayland.systemd.target];
    };
    services.night-light-tz-restart = {
      Unit.Description = "Restart the night light on the new timezone";
      Service = {
        Type = "oneshot";
        ExecStart = "${lib.getExe' pkgs.systemd "systemctl"} --user try-restart wlsunset.service wlsunset@*.service";
      };
    };
  };
}
