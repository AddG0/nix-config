# Plymouth keeps its last frame until the next graphical screen draws; with textGreeter only an autologin straight into a session keeps it.
{
  textGreeter ? false,
}: {
  config,
  lib,
  ...
}: {
  systemd.services.plymouth-quit.serviceConfig.ExecStart = lib.mkIf (config.boot.plymouth.enable && (!textGreeter || config.services.displayManager.autoLogin.enable)) [
    ""
    "-${config.boot.plymouth.package}/bin/plymouth quit --retain-splash"
  ];
}
