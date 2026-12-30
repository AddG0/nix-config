{pkgs, ...}: {
  nix = {
    gc.automatic = true;

    gc = {
      options = "--delete-older-than 10d";
    };
  };

  environment.systemPackages = with pkgs; [
    nh # friendlier rebuild, search and clean commands
  ];
}
