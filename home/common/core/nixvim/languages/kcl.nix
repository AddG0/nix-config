# KCL (a configuration language) support in nvim: filetype, LSP and formatter.
{
  config,
  pkgs,
  lib,
  ...
}:
lib.mkIf config.languages.kcl.enable {
  # Neovim's builtin detection maps `.k` to `kwt` (Kimwitu++), not KCL — force it.
  extraConfigLua = ''
    vim.filetype.add({ extension = { k = "kcl" } })
  '';

  # nixvim leaves kcl-language-server unpackaged; both it and kcl are Linux-only in nixpkgs.
  plugins.lsp.servers.kcl = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    enable = true;
    package = pkgs.kcl-language-server;
  };

  # conform's `kcl` formatter runs `kcl fmt`; autoInstall resolves it to pkgs.kcl.
  plugins.conform-nvim.settings.formatters_by_ft.kcl =
    lib.mkIf pkgs.stdenv.hostPlatform.isLinux ["kcl"];
}
