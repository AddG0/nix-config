# Markdown in nvim: LSP, lint, rendering and a stylix-themed browser preview.
{
  config,
  lib,
  muted,
  pkgs,
  colors,
  fonts,
  ...
}: let
  c = colors;
  # Real CSS vars, not @placeholder@ substitution, keep the templates valid CSS for prettier.
  themeCss = name: file:
    pkgs.writeText name ''
      :root {
        --base00: ${c.base00};
        --base01: ${c.base01};
        --base02: ${c.base02};
        --base03: ${c.base03};
        --base04: ${c.base04};
        --base05: ${c.base05};
        --base06: ${c.base06};
        --base07: ${c.base07};
        --base08: ${c.base08};
        --base09: ${c.base09};
        --base0A: ${c.base0A};
        --base0B: ${c.base0B};
        --base0C: ${c.base0C};
        --base0D: ${c.base0D};
        --base0E: ${c.base0E};
        --base0F: ${c.base0F};
        --text-muted: ${muted.text};
        --ui-muted: ${muted.ui};
        --font-sans: "${fonts.sansSerif.name}";
        --font-mono: "${fonts.monospace.name}";
      }
      ${builtins.readFile file}
    '';

  markdownlintConfig = pkgs.writeText "markdownlint.json" (builtins.toJSON {
    default = true;
    MD013 = false; # line length: noise for prose, we don't hard-wrap markdown
  });
in
  lib.mkIf config.languages.markdown.enable {
    # Markdown LSP: links, headings and references.
    plugins.lsp.servers.marksman = {
      enable = true;
      # FLAKE-UPDATE: drop with the identical gate in ../nix.nix (neovim#32074, milestone 0.13): marksman reloads diffview:// docs from disk on didClose, and the IO error kills it.
      extraOptions.root_dir.__raw = ''
        function(bufnr, on_dir)
          local uri = vim.uri_from_bufnr(bufnr)
          if not vim.startswith(uri, "file://") or uri:find("/%.git/") then return end
          on_dir() -- nil root: vim.lsp.start still resolves root_markers
        end
      '';
    };

    # marksman exits 143 (SIGTERM) on teardown; nvim misreports it as a crash.
    extraConfigLua = ''
      vim.schedule(function() -- defer so we wrap snacks.notifier's vim.notify
        local notify = vim.notify
        vim.notify = function(msg, level, opts)
          if type(msg) == "string"
            and msg:match("^Client marksman quit with exit code 143 and signal 0") then
            return
          end
          return notify(msg, level, opts)
        end
      end)
    '';

    # In-buffer rendering; the live view, with snacks.image for diagrams.
    plugins.render-markdown.enable = true;

    # ```mermaid blocks render inline via kitty graphics; needs mmdc + imagemagick (extraPackages).
    plugins.snacks.settings.image.enabled = true;

    # One-shot snapshot: live refresh is broken on nvim 0.12; nixpkgs' peek.nvim lacks its Deno bundle.
    plugins.markdown-preview = {
      enable = true;
      settings = {
        # The default closes the preview as soon as focus moves to the browser.
        auto_close = 0;
        markdown_css = "${themeCss "markdown-preview.css" ./preview.css}";
        highlight_css = "${themeCss "markdown-preview-highlight.css" ./highlight.css}";
      };
    };

    plugins.lint = {
      lintersByFt.markdown = ["markdownlint"];
      autoInstall.overrides.markdownlint = pkgs.markdownlint-cli; # nvim-lint's name for it differs from the package's
      # Overriding args drops nvim-lint's default, so keep --stdin.
      linters.markdownlint.args = ["--config" "${markdownlintConfig}" "--stdin"];
    };

    extraPackages = with pkgs; [
      mermaid-cli # mmdc, turns mermaid blocks into images
      imagemagick # converts images for snacks.image
      ghostscript # imagemagick's PDF rasterizer
    ];

    keymaps = [
      {
        mode = "n";
        key = "<leader>cp";
        action = "<cmd>MarkdownPreview<cr>";
        options.desc = "Markdown preview (browser, open)";
      }
    ];
  }
