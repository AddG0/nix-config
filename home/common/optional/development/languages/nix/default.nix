# Nix development tools and the nix-search package picker.
{
  pkgs,
  inputs,
  ...
}: let
  nix-search = pkgs.writeShellApplication {
    name = "nix-search";
    runtimeInputs = with pkgs; [
      nix-search-tv # Required by nixpkgs.sh
      fzf # Required by nixpkgs.sh
      gawk # Required by nixpkgs.sh
    ];
    text = builtins.readFile ./nixpkgs.sh;
  };
in {
  imports = [
    inputs.nix-index-database.homeModules.nix-index
  ];

  programs.nix-index.enable = true;

  home.packages = with pkgs; [
    nix-search # the picker above, not nixpkgs' nix-search
    fh # FlakeHub CLI
    nix-melt # TUI flake.lock viewer
    nix-init # generates a package from a URL
    hydra-check # a package's build status on Hydra, the nixpkgs build farm
    nix-output-monitor # provides `nom`, nix with a readable build log
    nix-tree # browses a store path's dependencies
    nix-search-tv # package search source for fuzzy finders
    alejandra # Nix formatter
  ];

  home.shellAliases = {
    nixpkgs-fmt = "alejandra";
  };
}
