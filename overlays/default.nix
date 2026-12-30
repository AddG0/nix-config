# Composes every overlay file: `common` ones apply everywhere, those under `nixos`/`darwin` only on that platform.
{inputs, ...}: let
  inherit (inputs.nixpkgs) lib;

  overlayFiles = import ./overlay-files.nix {inherit lib;};
  importAll = map (file: import file {inherit inputs;});

  # So files under nixos/ and darwin/ need no `lib.optionalAttrs` guard of their own.
  guardPlatform = isPlatform: overlays:
    map (overlay: final: prev:
      lib.optionalAttrs (isPlatform prev.stdenv) (overlay final prev))
    overlays;
in {
  default = lib.composeManyExtensions (
    # First: the common/development/vscode overlays extend its vscode-marketplace* namespaces.
    [inputs.nix-vscode-extensions.overlays.default]
    ++ [
      (import ./sets.nix {inherit inputs;})
      (import ./packages.nix {inherit inputs;})
    ]
    ++ importAll overlayFiles.common
    ++ guardPlatform (stdenv: stdenv.hostPlatform.isLinux) (importAll overlayFiles.nixos)
    ++ guardPlatform (stdenv: stdenv.hostPlatform.isDarwin) (importAll overlayFiles.darwin)
    # Builds broken on the current pin; `just check-workarounds` finds the ones a bump fixed.
    ++ importAll overlayFiles.workarounds
  );
}
