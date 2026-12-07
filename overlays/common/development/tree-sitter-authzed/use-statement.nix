# SpiceDB grammar can't parse `use expiration`; patched at buildGrammar so every nvim-treesitter grammar list gets it. Drop once mleonidas/tree-sitter-authzed parses `use`.
_: _final: prev: {
  tree-sitter = prev.tree-sitter.overrideAttrs (old: {
    passthru =
      old.passthru
      // {
        buildGrammar = args:
          old.passthru.buildGrammar (
            if args.language == "authzed"
            then
              args
              // {
                generate = true;
                patches = (args.patches or []) ++ [./patches/use-statement.patch];
              }
            else args
          );
      };
  });

  # nvim-treesitter's authzed queries predate the patch; its query packages link these files.
  vimPlugins = prev.vimPlugins.extend (_: vprev: {
    nvim-treesitter = vprev.nvim-treesitter.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          cat ${./use-statement.scm} >> runtime/queries/authzed/highlights.scm
        '';
    });
  });
}
