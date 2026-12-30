# The flake checks behind `nix flake check`, one file per kind.
{...}: {
  imports = [
    ./formatting.nix # treefmt
    ./pre-commit-checks.nix
    ./packages.nix
    ./tests.nix # Every tests/<kind>.nix under modules/, home/, lib/ and checks/, named <kind>:<area>[:<sub>]
    ./devshells.nix
    ./nvim-darwin.nix # Eval-guard: standalone nvim must build on aarch64-darwin
    ./configurations.nix # Eval-guards: home/darwin configs, base extension, stock-lib importers
  ];
}
