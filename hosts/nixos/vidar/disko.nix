# The disk `just bootstrap` wipes for this host, and its nixos-facter hardware report.
{
  inputs,
  lib,
  ...
}: {
  imports = [
    inputs.disko.nixosModules.disko
    (lib.custom.relativeToHosts "common/disks/ext4-disk.nix")
  ];

  _module.args.disk = "/dev/disk/by-id/nvme-KINGSTON_SNV2S2000G_50026B778596F006";

  hardware.facter.reportPath = ./facter.json;
}
