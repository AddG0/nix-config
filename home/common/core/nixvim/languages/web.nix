# Web support in nvim: HTML, CSS and TypeScript servers, formatters and linters.
{
  config,
  customPkgs,
  lib,
  ...
}:
lib.mkIf config.languages.web.enable {
  plugins = {
    lsp.servers.html.enable = true;
    lsp.servers.cssls.enable = true;
    lsp.servers.cssmodules_ls = {
      enable = true;
      package = customPkgs.cssmodules-language-server;
    };

    lsp.servers.ts_ls = {
      enable = true;
      # ts_ls sends no inlay hints until these preferences are set.
      settings = let
        inlayHints = {
          includeInlayParameterNameHints = "all";
          includeInlayParameterNameHintsWhenArgumentMatchesName = false;
          includeInlayFunctionLikeReturnTypeHints = true;
        };
      in {
        typescript = {inherit inlayHints;};
        javascript = {inherit inlayHints;};
      };
    };
    neotest.adapters.jest.enable = true;

    conform-nvim.settings.formatters_by_ft = {
      typescript = ["prettierd"]; # prettier as a daemon
      javascript = ["prettierd"];
      typescriptreact = ["prettierd"];
      javascriptreact = ["prettierd"];
    };
  };

  # ts_ls races documentHighlight before didOpen and errors; without it illuminate (highlights the word under the cursor) falls back to treesitter.
  autoCmd = [
    {
      event = "LspAttach";
      callback.__raw = ''
        function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client and client.name == "ts_ls" then
            client.server_capabilities.documentHighlightProvider = false
          end
        end
      '';
    }
  ];
}
