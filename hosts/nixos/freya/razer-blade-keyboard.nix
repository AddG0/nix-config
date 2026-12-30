# Razer Blade 16 (2025) macro keys: M3/M4 send KEY_UNKNOWN and M5 Teams' Meta+Alt+K, so they become F13/F14/F15 (M1/M2 stay PageUp/Down).
{
  config,
  lib,
  ...
}: {
  # M3 (700d5) and M4 (700d3) send proprietary scancodes the kernel can't name; as F13/F14 anything can bind them.
  services.udev.extraHwdb = ''
    evdev:input:b0003v1532p02E0*
     KEYBOARD_KEY_700d5=f13
     KEYBOARD_KEY_700d3=f14
  '';

  # M5 is a real 3-key chord hwdb can't remap; keyd matches only its most specific id, so this extends the shared default settings.
  services.keyd.keyboards.razer-blade = {
    ids = ["1532:02e0"];
    settings = lib.recursiveUpdate config.services.keyd.keyboards.default.settings {
      "meta+alt".k = "f15";
    };
  };
}
