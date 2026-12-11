# The Beyond 2e's eye cameras as an MJPEG stream on localhost, for eye-tracking software; started by the baballonia service.
{
  lib,
  customPkgs,
  ...
}: let
  inherit ((import ./_eye-tracking.nix).cameras) service port url;
in {
  systemd.user.services.${service} = {
    Unit = {
      Description = "Bigscreen Beyond 2e eye cameras at ${url}";
      # Started by Baballonia's service; the cameras and a CPU core stay off otherwise.
      StopWhenUnneeded = true;
    };
    Service = {
      ExecStart = "${lib.getExe customPkgs.go-bsb-cams} -port ${toString port}";
      # The cameras vanish whenever the headset or link box loses power.
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
