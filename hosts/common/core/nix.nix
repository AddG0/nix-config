{
  config,
  self,
  lib,
  isDarwin,
  ...
}: let
  # Registry entries as legacy channels, so NIX_PATH-based commands match the flake.
  registryPath = lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry;
in {
  nix = {
    # This will add each flake input as a registry
    # To make nix3 commands consistent with your flake
    # registry = lib.mapAttrs (_: value: { flake = value; }) inputs;

    nixPath = lib.mkIf isDarwin registryPath;

    settings = {
      nix-path = lib.mkIf (!isDarwin) registryPath;
      # See https://jackson.dev/post/nix-reasonable-defaults/
      connect-timeout = 5;
      log-lines = 25;
      min-free = 128000000; # 128MB
      max-free = 1000000000; # 1GB

      # Increase concurrent downloads from binary caches
      max-substitution-jobs = 128; # Default is 16

      max-jobs = lib.mkDefault "auto";
      cores = 0; # Let each build use all available cores on the builder (auto-detect)

      trusted-users = [config.hostSpec.primaryUsername];

      # Performance optimizations
      eval-cache = true; # Enable evaluation caching for faster rebuilds

      experimental-features = [
        "nix-command"
        "flakes"
        # Lets trusted users pass a token (via impure-env, declared in a FOD's
        # impureEnvVars) into fixed-output builds to fetch private git npm deps.
        "configurable-impure-env"
      ];
      extra-nix-path = "nixpkgs=flake:nixpkgs";
      # Lower is queried first; these lists merge across modules, so order here means nothing.
      substituters = [
        "https://cache.nixos.org?priority=40"
        "https://nix-community.cachix.org?priority=41"
        "https://nixpkgs-python.cachix.org?priority=42"
        "https://cache.nixos-cuda.org?priority=50"
        # Determinate Nix's own builds, which gitops' CI job image pins and nothing else caches.
        "https://install.determinate.systems?priority=45"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "nixpkgs-python.cachix.org-1:hxjI7pFxTyuTHn2NkvWCrAUcNZLNS3ZAvfYNuYifcEU="
        "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
        "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
      ];
      warn-dirty = false;
      # Dedup on write: a later `nix-store --optimise` swaps the inode under running binaries, and 1Password rejects a browser whose exe reads "(deleted)".
      auto-optimise-store = true;
    };
  };

  nixpkgs = {
    # you can add global overlays here
    overlays = [
      self.overlays.default
    ];
    # Allow unfree packages
    config = {
      allowUnfree = true;
    };
  };
}
