#############################################################
#
#  heimdall - Raspberry Pi 4 Model B voice satellite.
#
###############################################################
{lib, ...}: {
  imports = lib.flatten [
    (with lib.custom.optional.hosts.nixos; [hardware.raspberry-pi-4])
    (with lib.custom.optional.hosts.nixos.services; [openssh])
  ];

  hostSpec = {
    hostName = baseNameOf ./.;
    hostType = "server";
    isMinimal = true;
    # Not in nix-secrets yet.
    disableSops = true;
  };

  networking.networkmanager.enable = true;

  time.timeZone = "America/Chicago";
}
