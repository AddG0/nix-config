# The scripts' shell logic: the shared helpers.sh, build-overlaid-packages.sh's verdict, modpack.sh's Modrinth checks, rebuild.sh's target host, and write-image.sh's drive checks.
{
  harness,
  pkgs,
  ...
}:
harness.bats "scripts" [./helpers.bats ./build-overlaid-packages.bats ./modpack.bats ./rebuild.bats ./write-image.bats] {
  nativeBuildInputs = [pkgs.jq];
  helpers = ../helpers.sh;
  buildOverlaidPackages = ../build-overlaid-packages.sh;
  modpack = ../modpack.sh;
  rebuild = ../rebuild.sh;
  writeImage = ../write-image.sh;
}
