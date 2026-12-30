# Secure Boot through Lanzaboote, which signs NixOS's boot files with our own keys.
{
  pkgs,
  lib,
  inputs,
  ...
}: {
  imports = [
    inputs.lanzaboote.nixosModules.lanzaboote
  ];
  environment.systemPackages = [
    # For debugging and troubleshooting Secure Boot.
    pkgs.sbctl
  ];

  # Lanzaboote replaces systemd-boot, which installer-generated configs turn on.
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
    # Enrolls only in firmware Setup Mode, so enrolled hosts are untouched.
    autoEnrollKeys.enable = true;
  };
}
