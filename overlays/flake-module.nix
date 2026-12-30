# Every overlay under overlays/, exported as overlays.default for this flake's hosts and for other flakes.
{inputs, ...}: {
  flake = {
    overlays = import ./default.nix {inherit inputs;};
  };
}
