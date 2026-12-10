# Bigscreen Beyond 2 / 2e HID access, for SteamVR and the Bigscreen Utility.
{pkgs, ...}: {
  # Duplicates Steam's 60-steam-vr.rules, and 99-local runs too late for uaccess.
  services.udev.extraRules = ''
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0101", TAG+="uaccess", MODE="0660"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0202", TAG+="uaccess", MODE="0660"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0105", TAG+="uaccess", MODE="0660"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="4004", TAG+="uaccess", MODE="0660"
  '';

  # The headset's error mode (1001), for Utility recovery; unproven, never seen. 70-, before 73-seat-late applies uaccess.
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/70-bigscreen-beyond.rules" ''
      SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="1001", TAG+="uaccess", MODE="0660"
    '')
  ];
}
