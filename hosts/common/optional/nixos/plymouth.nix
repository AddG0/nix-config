# Plymouth boot splash, with a silent boot so no console text shows around it.
{
  lib,
  pkgs,
  ...
}: {
  boot = {
    plymouth = {
      enable = true;
      theme = lib.mkDefault "flame";
      themePackages = [
        (pkgs.adi1090x-plymouth-themes.override {selected_themes = ["flame"];})
      ];
    };

    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "splash"
      "boot.shell_on_fail" # offers a root shell if stage 1 fails
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
    ];
    # Hides the boot menu; any key still opens it.
    loader.timeout = 0;
    loader.systemd-boot.consoleMode = "max";
  };
}
