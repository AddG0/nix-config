# t3code from nixpkgs-unstable, which takes releases days before nixos-unstable;
# composed first so overlays/common/development/t3code patch this one.
#
# Held at 0.1.18 ahead of it, with hashes and --frozen-store from NixOS/nixpkgs#607480.
# FLAKE-UPDATE: drop the override once `nix eval .#nixosConfigurations.demon.pkgs.unstable.t3code.version` is 0.1.18 or later.
_: final: _prev: {
  t3code = final.unstable.t3code.override {
    t3code-unwrapped = final.unstable.t3code.unwrapped.overrideAttrs (old: {
      version = "0.1.18";
      src = old.src.override {
        hash = "sha256-XZCFcfX3hXEYxmWjqo+18tLf/pGuvkUye1K8WXK9L04=";
      };
      pnpmDeps = old.pnpmDeps.overrideAttrs {
        outputHash = "sha256-17nEz52MVS4lZkP5sPaOuLJAxJvj8AUhn0M5lm3eUZA=";
      };
      # Keeps pnpm from writing to the read-only store index during offline installs.
      pnpmInstallFlags = (old.pnpmInstallFlags or []) ++ ["--frozen-store"];
      installPhase = let
        anchor = "--frozen-lockfile \\";
      in
        assert final.lib.assertMsg (final.lib.hasInfix anchor old.installPhase)
        "t3code: installPhase no longer has `${anchor}` to add --frozen-store to";
          builtins.replaceStrings [anchor] ["--frozen-lockfile --frozen-store \\"] old.installPhase;
    });
  };
}
