{
  harness,
  lib,
  pkgs,
  ...
}:
harness.bats "code-standards-comment-block-test" [./comment-block.bats] {
  nativeBuildInputs = [pkgs.jq];
  hook = lib.getExe (import ../hooks.nix {inherit pkgs;});
}
