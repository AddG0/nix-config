{inputs, ...}: {
  # Consumers read inputs.self.lib: flake-parts doesn't propagate a `_module.args.lib` override to sibling modules.
  flake.lib = inputs.nixpkgs.lib.extend (_self: _super: {
    custom = import ./default.nix {inherit (inputs.nixpkgs) lib;};
  });
}
