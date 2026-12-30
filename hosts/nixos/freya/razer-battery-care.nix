# Razer Blade battery charge cap through UPower, so noctalia's Control Center offers it; the EC and UPower keep whether it's on.
{
  config,
  pkgs,
  customPkgs,
  ...
}: let
  razer-battery-care = config.boot.kernelPackages.callPackage ../../../pkgs/razer-battery-care {};

  # hid-generic claims the Blade first and the HID bus never rebinds on its own; openrazer does the same.
  bind = pkgs.writeShellScript "razer-battery-care-bind" ''
    set -eu
    dev="$1"

    [ -d /sys/bus/hid/drivers/razer-battery-care ] ||
      ${pkgs.kmod}/bin/modprobe razer_battery_care

    if [ -d /sys/bus/hid/drivers/hid-generic/"$dev" ]; then
      printf '%s' "$dev" > /sys/bus/hid/drivers/hid-generic/unbind
    fi

    # Every interface, not just the EC's: hid-generic stands aside for any driver
    # whose id_table matches, so a skipped one is left with no driver at all.
    if [ ! -d /sys/bus/hid/drivers/razer-battery-care/"$dev" ]; then
      printf '%s' "$dev" > /sys/bus/hid/drivers/razer-battery-care/bind
    fi
  '';
in {
  boot.extraModulePackages = [razer-battery-care];
  # UPower latches threshold support when the battery appears, so it must start after the driver binds (driver ~10 s, upower ~59 s).
  boot.kernelModules = ["razer_battery_care"];

  # Instance suffixes (…02E0.0001) are allocation-ordered and shift per boot.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="hid", ENV{HID_ID}=="0003:00001532:000002E0", RUN+="${bind} $kernel"
  '';

  # UPower's polkit allow_active default needs a logind session; noctalia runs under user@.service and has none.
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.UPower.enable-charging-limit" &&
          subject.isInGroup("users")) {
        return polkit.Result.YES;
      }
    });
  '';

  # Reads the EC directly, for when the driver and the desktop disagree.
  environment.systemPackages = [customPkgs.razer-cli];
}
