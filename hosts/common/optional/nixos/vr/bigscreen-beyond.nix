# Bigscreen Beyond 2 / 2e device access, for SteamVR, the Bigscreen Utility and the eye cameras.
{pkgs, ...}: {
  # Duplicates Steam's 60-steam-vr.rules, and 99-local runs too late for uaccess.
  services.udev.extraRules = ''
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0101", TAG+="uaccess", MODE="0660"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0202", TAG+="uaccess", MODE="0660"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0105", TAG+="uaccess", MODE="0660"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="4004", TAG+="uaccess", MODE="0660"
  '';

  # 70-, before 73-seat-late applies uaccess.
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/70-bigscreen-beyond.rules" ''
      # The headset's error mode (1001), for Utility recovery; unproven, never seen.
      SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="1001", TAG+="uaccess", MODE="0660"
      # The eye cameras' USB device, which go-bsb-cams opens read-write since firmware v54 breaks V4L2.
      SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="35bd", ATTR{idProduct}=="0202", TAG+="uaccess"
    '')
  ];
}
