# Our package scope pkgs.addg (exposed by overlays/packages.nix), from pkgs/by-name: <name>/package.nix or <name>.nix; other dirs nest.
pkgs:
pkgs.lib.packagesFromDirectoryRecursive {
  inherit (pkgs) callPackage newScope;
  directory = ./by-name;
}
