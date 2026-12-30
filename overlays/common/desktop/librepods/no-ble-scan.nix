# librepods (AirPods features on Linux) BLE-scans forever while they are disconnected, flooding D-Bus with bluez updates in a busy room.
_: _final: prev:
prev.lib.optionalAttrs (prev ? librepods) {
  librepods = prev.librepods.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/no-ble-scan.patch];
  });
}
