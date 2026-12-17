# beat-saber-share-saves against fixture Proton prefixes; cases in ./share-saves.bats.
{
  harness,
  pkgs,
  ...
}:
harness.bats "beat-saber-share-saves" [./share-saves.bats] {
  nativeBuildInputs = [pkgs.bash pkgs.coreutils pkgs.findutils pkgs.jq];
  shareSaves = "${pkgs.callPackage ../share-saves.nix {}}/bin/beat-saber-share-saves";
}
