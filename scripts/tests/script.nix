# The scripts' shell logic: the shared helpers.sh, build-overlaid-packages.sh's verdict, modpack.sh's Modrinth checks, and rebuild.sh's target host.
{
  harness,
  pkgs,
  ...
}:
harness.bats "scripts" [./helpers.bats ./build-overlaid-packages.bats ./modpack.bats ./rebuild.bats] {
  nativeBuildInputs = [pkgs.jq];
  helpers = ../helpers.sh;
  buildOverlaidPackages = ../build-overlaid-packages.sh;
  modpack = ../modpack.sh;
  rebuild = ../rebuild.sh;
}
