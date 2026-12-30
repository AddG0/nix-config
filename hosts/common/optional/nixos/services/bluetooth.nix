{pkgs, ...}: {
  environment.systemPackages = [pkgs.bluetui]; # Bluetooth TUI
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  hardware.bluetooth.settings = {
    General = {
      Experimental = true; # BlueZ's experimental D-Bus interfaces, such as battery levels
      # AirPods advertise only briefly when they leave the case; without this BlueZ often misses it.
      FastConnectable = true;
      JustWorksRepairing = "always"; # a known device may pair again without a prompt
    };
    Policy = {
      AutoEnable = true;
      # A2DP only (110a source, 110b sink): AirPods reject a reconnected HFP and the retry loop drops A2DP too.
      ReconnectUUIDs = "0000110a-0000-1000-8000-00805f9b34fb,0000110b-0000-1000-8000-00805f9b34fb";
      ReconnectAttempts = 7;
      ReconnectIntervals = "1,2,4,8,16,32,64";
    };
  };
}
