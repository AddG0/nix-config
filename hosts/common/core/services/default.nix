# Core services shared by NixOS and darwin, one file each.
{lib, ...}: {
  imports = lib.custom.scanPaths ./.;
}
