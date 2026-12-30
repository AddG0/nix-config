# librepods orphans a `bluetoothctl connect` that times out, and the orphan holds the device, so every retry hangs 30 s; kill it (connectToAirPods()).
_: _final: prev:
prev.lib.optionalAttrs (prev ? librepods) {
  librepods = prev.librepods.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./patches/kill-hung-bluetoothctl.patch];
  });
}
