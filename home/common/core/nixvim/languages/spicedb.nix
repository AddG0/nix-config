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

  # No SpiceDB icon in the set; borrow `.sql`'s database glyph for both lookup paths.
  extraConfigLua = ''
    do
      local devicons = require("nvim-web-devicons")
      local icon, color, cterm_color = devicons.get_icon_colors("schema.sql", "sql")
      devicons.set_icon({ zed = { icon = icon, color = color, cterm_color = cterm_color, name = "SpiceDB" } })
      devicons.set_icon_by_filetype({ authzed = "zed" })
    end
  '';
}
