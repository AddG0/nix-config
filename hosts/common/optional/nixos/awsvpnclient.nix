# AWS VPN Client's privileged daemon; the GUI and its stylix palette are per-user in home/common/optional/awsvpnclient.nix.
{inputs, ...}: {
  imports = [inputs.awsvpnclient-nix.nixosModules.default];

  services.awsvpnclient = {
    enable = true;
    installGui = false;
  };
}
