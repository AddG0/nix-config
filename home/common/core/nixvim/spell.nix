{pkgs, ...}: {
  # typos flags only known misspellings, so unlike cspell it stays quiet on identifiers.
  plugins.lsp.servers.typos_lsp.enable = true;

  extraPackages = [pkgs.cspell]; # dictionary spell checker; project words go in a cspell.json at that repo's root

  # cspell is noisy on code, so prose only; nvim-lint has no filetype wildcard, so run it directly.
  autoCmd = [
    {
      event = ["BufReadPost" "BufWritePost" "InsertLeave"];
      callback.__raw = ''
        function()
          local ft = vim.bo.filetype
          if ft == "markdown" or ft == "text" or ft == "gitcommit" then
            require("lint").try_lint("cspell")
          end
        end
      '';
    }
  ];
}
