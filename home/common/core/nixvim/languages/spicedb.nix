{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.languages.spicedb.enable {
  # Neovim detects `.zed` as `authzed`; lspconfig has no SpiceDB server.
  lsp.servers.spicedb = {
    enable = true;
    config = {
      cmd = ["${pkgs.spicedb}/bin/spicedb" "lsp" "--stdio" "--skip-release-check"];
      filetypes = ["authzed"];
      root_markers = [".git"];
    };
  };
}
