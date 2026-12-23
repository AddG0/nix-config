#############################################################
#
#  vidar - asgard k3s worker
#  NixOS running on i9-13900H, Iris Xe, 64GB RAM, 2TB NVMe
#
###############################################################
{
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = lib.flatten [
    (lib.custom.scanPaths ./.)

    #################### Hardware ####################
    inputs.hardware.nixosModules.common-cpu-intel
    inputs.hardware.nixosModules.common-gpu-intel
    inputs.hardware.nixosModules.common-pc-ssd

    #################### Misc Inputs ####################

    (with lib.custom.optional.hosts.nixos; [nix-builders.builder nix-secrets-deploy-key static-networking])
    (with lib.custom.optional.hosts.nixos.services; [
      kubernetes.clusters.asgard
      openssh # allow remote SSH access
    ])
  ];

  nix.git-sync = {
    enable = true;
    schedule = "04:20";
  };

  networking = {
    enableIPv6 = false;
    interfaces.enp2s0.wakeOnLan.enable = true;
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
    timeout = 3;
  };

  hostSpec = {
    hostName = "vidar";
    hostPlatform = "x86_64-linux";
    colmena.enable = true;
    hostType = "server";
  };

  time.timeZone = "America/Chicago";
}
