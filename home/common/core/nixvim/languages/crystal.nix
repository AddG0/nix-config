# Crystal support in nvim: tree-sitter grammar, crystalline LSP and ameba lint.
{
  config,
  lib,
  pkgs,
  ...
}: let
  tsCrystal = pkgs.tree-sitter-grammars.tree-sitter-crystal;

  # Its queries sit in queries/nvim/, deeper than grammarToPlugin looks.
  crystalGrammar = pkgs.vimUtils.toVimPlugin (
    pkgs.runCommandLocal "nvim-treesitter-grammar-crystal" {} ''
      mkdir -p $out/parser $out/queries/crystal
      ln -s ${tsCrystal}/parser $out/parser/crystal.so
      ln -s ${tsCrystal}/queries/nvim/*.scm $out/queries/crystal/
    ''
  );
in
  lib.mkIf config.languages.crystal.enable {
    # vim-crystal for indent + commentstring: no indents.scm, no ts-comments entry.
    extraPlugins = [crystalGrammar pkgs.vimPlugins.vim-crystal];
    globals.crystal_define_mappings = 0; # its ftplugin rebinds gd over the LSP map

    # crystalline execs `crystal env` at startup and dies without it.
    extraPackages = [pkgs.crystal pkgs.pkg-config];

    plugins.lsp.servers.crystalline.enable = true;
    plugins.conform-nvim.settings.formatters_by_ft.crystal = ["crystal"];

    plugins.lint = {
      lintersByFt.crystal = ["ameba"];
      linters.ameba.cmd = "ameba"; # nvim-lint defaults to shards' vendored bin/ameba
    };
  }
