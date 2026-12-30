# Locks the session when Add's WHOOP band's signal fades, and unlocks when it returns.
{
  services.bt-proximity = {
    enable = true;
    deviceServiceUuid = "0000180d-0000-1000-8000-00805f9b34fb"; # 0x180d, the standard Heart Rate service
    deviceName = "Add's WHOOP";
    proximityTimeout = 90.0;
    lockThreshold = -80; # dBm; closer to 0 is nearer
    unlockThreshold = -68;
    rssiSamples = 4;
  };
}
