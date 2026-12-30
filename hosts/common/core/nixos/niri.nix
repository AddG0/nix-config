# niri-flake on every host, so home modules can set `programs.niri.*` ungated; the niri suite enables it.
{
  inputs,
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [inputs.niri.nixosModules.niri];

  # Every host: home settings reference the package even where niri is off.
  # FLAKE-UPDATE: drop once niri-flake's niri-stable builds here; its 2026-08-04 pin wants the removed libdisplay-info_0_2.
  programs.niri.package = pkgs.niri;

  # Serves only niri-flake's own builds, and we run nixpkgs' niri.
  niri-flake.cache.enable = false;

  # Ties niri-flake's config.kdl to the system enable, as Hyprland's is; nulling `config`, unlike forcing the file off, also skips the KDL render.
  home-manager.sharedModules = [
    {programs.niri.config = lib.mkIf (!config.programs.niri.enable) (lib.mkForce null);}
  ];
}
