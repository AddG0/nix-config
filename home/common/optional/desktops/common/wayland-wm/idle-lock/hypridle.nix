# hypridle, Hyprland's idle daemon: how to lock, unlock and behave around sleep.
{
  config,
  lib,
  pkgs,
  ...
}: {
  services.hypridle = {
    enable = true;
    settings.general = {
      lock_cmd = "pidof hyprlock || hyprlock";
      # SIGUSR1 is hyprlock's graceful unlock (hyprwm/hyprlock#756), so `loginctl unlock-session` dismisses it.
      unlock_cmd = "${pkgs.procps}/bin/pkill -USR1 hyprlock";
      before_sleep_cmd = "loginctl lock-session";
      after_sleep_cmd = "${lib.getExe config.desktop.session.dpmsCommand} on";
      # 3 holds off sleep until hyprlock is on screen; the default suspends mid-render and wakes to a garbled lock (hyprwm/hypridle#146).
      inhibit_sleep = 3;
    };
  };
}
