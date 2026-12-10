# Raspberry Pi 4 Model B booting the mainline kernel from an SD image: `just flash <host>` builds and writes it.
{
  inputs,
  lib,
  pkgs,
  modulesPath,
  ...
}: {
  imports = [
    (modulesPath + "/installer/sd-card/sd-image-aarch64.nix")
    inputs.hardware.nixosModules.raspberry-pi-4
  ];

  hostSpec.hostPlatform = "aarch64-linux";

  # nixos-hardware defaults to the vendor kernel, which is uncached and black-screened at boot (nixpkgs #270343).
  boot.kernelPackages = pkgs.linuxPackages;

  # nixos-hardware's firmware module writes the SD image's boot partition, and leaves U-Boot out unless asked.
  hardware.raspberry-pi.firmware.uboot.enable = true;
  # The vendor device trees target the vendor kernel; boot the mainline kernel with its own.
  boot.loader.generic-extlinux-compatible.useGenerationDeviceTree = true;

  # sd-image-aarch64 pulls in profiles/base, which enables ZFS and its kernel module build.
  boot.supportedFilesystems.zfs = lib.mkForce false;

  # FLAKE-UPDATE: drop once nixpkgs reads partNum from /sys/class/block (NixOS/nixpkgs#554294).
  # util-linux 2.42 pads lsblk's MAJ:MIN, so the stock script hands sfdisk "2  " and the root never grows.
  systemd.services.expand-root-partition.script = lib.mkForce ''
    rootPart=$(${lib.getExe' pkgs.util-linux "findmnt"} -n -o SOURCE /)
    bootDevice=$(${lib.getExe' pkgs.util-linux "lsblk"} -npo PKNAME "$rootPart")
    partNum=$(< "/sys/class/block/''${rootPart##*/}/partition")
    echo ",+," | ${lib.getExe' pkgs.util-linux "sfdisk"} -N"$partNum" --no-reread "$bootDevice"
    ${lib.getExe' pkgs.parted "partprobe"}
    ${lib.getExe' pkgs.e2fsprogs "resize2fs"} "$rootPart"
  '';

  zramSwap.enable = true;
}
