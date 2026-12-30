# zephy's ASUS laptop extras: keyboard lighting and fan curves through asusd, asusctl's daemon.
{
  pkgs,
  lib,
  ...
}: {
  systemd.user.services."asus-keyboard-light" = {
    description = "Set ASUS keyboard lights at startup";
    wantedBy = ["default.target"];
    serviceConfig = {
      ExecStart = "${pkgs.asusctl}/bin/asusctl -k high && ${pkgs.asusctl}/bin/asusctl aura rainbow-wave";
    };
  };

  services = {
    asusd = {
      enable = lib.mkDefault true;

      # Ramps fans early to stop thermal throttling while gaming; each curve is exactly 8 (°C, pwm 0-255) points.
      fanCurvesConfig = {
        text = ''
          (
            profiles: (
              balanced: [
                (
                  fan: CPU,
                  pwm: (0, 13, 26, 51, 77, 127, 178, 217),
                  temp: (30, 45, 55, 60, 65, 75, 85, 90),
                  enabled: true,
                ),
                (
                  fan: GPU,
                  pwm: (0, 13, 26, 51, 77, 127, 178, 217),
                  temp: (30, 45, 55, 60, 65, 75, 85, 90),
                  enabled: true,
                ),
              ],
              performance: [
                (
                  fan: CPU,
                  pwm: (89, 115, 153, 178, 191, 230, 255, 255),
                  temp: (30, 40, 50, 55, 60, 68, 75, 80),
                  enabled: true,
                ),
                (
                  fan: GPU,
                  pwm: (89, 115, 153, 178, 204, 242, 255, 255),
                  temp: (30, 40, 50, 55, 60, 65, 70, 75),
                  enabled: true,
                ),
              ],
              quiet: [
                (
                  fan: CPU,
                  pwm: (0, 0, 13, 26, 51, 102, 153, 204),
                  temp: (30, 45, 55, 65, 70, 80, 85, 95),
                  enabled: true,
                ),
                (
                  fan: GPU,
                  pwm: (0, 0, 13, 26, 51, 102, 153, 204),
                  temp: (30, 45, 55, 65, 70, 80, 85, 95),
                  enabled: true,
                ),
              ],
              custom: [],
            ),
          )
        '';
      };

      profileConfig = {
        text = ''
          (
            active_profile: Balanced,
            fan_curve_enabled: true,
            mini_led_mode: false,
            profile_on_mains: Balanced,
            profile_on_battery: Quiet,
          )
        '';
      };
    };
  };
}
