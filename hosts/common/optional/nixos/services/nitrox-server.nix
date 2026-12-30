# Nitrox, the Subnautica multiplayer server, run from the Steam install's game files.
{
  inputs,
  config,
  ...
}: {
  imports = [inputs.nitrox-nix.nixosModules.default];
  services.nitrox-server = {
    enable = true;
    openFirewall = true;
    subnauticaPath = "/home/${config.hostSpec.primaryUsername}/.local/share/Steam/steamapps/common/Subnautica";
  };
}
