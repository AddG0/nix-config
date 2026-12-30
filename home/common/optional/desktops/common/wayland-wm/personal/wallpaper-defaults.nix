# Installs the shared wallhaven.cc set as the default wallpaper folder, which disables the stylix-image seed.
{pkgs, ...}: {
  wallpapers.images.default = import ../../../_wallhaven.nix {inherit pkgs;};
}
