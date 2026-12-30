# Editor options for nvim, LazyVim-style defaults; the leader key is in ./core.nix, colours come from stylix.
{
  config,
  lib,
  ...
}: {
  globals.maplocalleader = "\\";

  opts = {
    autowrite = true;
    completeopt = "menu,menuone,noselect";
    conceallevel = 2; # hide markup such as markdown's ** and link URLs
    confirm = true;
    cursorline = true;
    # 0.12 defaults + histogram (beats myers on moved blocks); linematch 40→60 for larger restructures.
    diffopt = "internal,filler,closeoff,indent-heuristic,inline:char,linematch:60,algorithm:histogram";
    expandtab = true;
    # Everything open, so only nvim-origami's auto-collapsed imports (editor.nix) are folded.
    foldlevel = 99;
    foldlevelstart = 99;
    formatoptions = "jcroqlnt"; # see :h fo-table
    grepformat = "%f:%l:%c:%m";
    grepprg = "rg --vimgrep";
    ignorecase = true;
    inccommand = "nosplit";
    laststatus = 3; # one status line for all windows
    list = true;
    mouse = "a";
    number = true;
    relativenumber = true;
    pumblend = 10; # completion menu transparency, in percent
    pumheight = 10;
    scrolloff = 4;
    sidescrolloff = 8;
    shiftround = true;
    shiftwidth = 2;
    signcolumn = "yes";
    smartcase = true;
    smartindent = true;
    splitbelow = true;
    splitkeep = "screen";
    splitright = true;
    # Without `blank`, restoring a session doesn't recreate an empty explorer window.
    sessionoptions = "buffers,curdir,tabpages,winsize,help,globals,skiprtp,folds";
    tabstop = 2;
    termguicolors = true;
    # window title: "<folder> – <file>", folder alone on no-name buffers
    title = true;
    titlestring = "%{fnamemodify(getcwd(), ':t') . (expand('%:t') != '' ? ' – ' . expand('%:t') : '')}";
    timeoutlen = 300;
    undofile = true;
    undolevels = 10000;
    updatetime = 200;
    virtualedit = "block";
    wildmode = "longest:full,full";
    winminwidth = 5;
    wrap = false;
  };

  # autoread acts only when a timestamp check runs, which Neovim never starts on its own.
  autoCmd = [
    {
      event = ["FocusGained" "BufEnter" "TermClose" "TermLeave"];
      command = "checktime";
    }
    # In a picker jump the modal swap prompt can't take input and aborts (E5108), so edit anyway and notify.
    {
      event = ["SwapExists"];
      callback.__raw = ''
        function(ev)
          vim.v.swapchoice = "e"
          vim.schedule(function()
            vim.notify("Swap file existed for " .. (ev.file or "?") .. " — opened anyway", vim.log.levels.WARN)
          end)
        end
      '';
    }
    {
      event = ["FileType"];
      pattern = ["markdown" "text" "gitcommit"];
      command = "setlocal wrap linebreak";
    }
    # Vim reuses a closed window's options for the buffer (`:h local-options`).
    {
      event = ["BufWinEnter"];
      desc = "Restore window options a stripped-down window left on the buffer";
      callback.__raw = ''
        function(ev)
          if vim.bo[ev.buf].buftype ~= "" then
            return
          end
          -- per buffer by design: markdown's `setlocal wrap linebreak` above,
          -- render-markdown's conceallevel, origami's collapsed imports
          local ft_owned = {wrap = true, conceallevel = true, foldlevel = true}
          -- foldcolumn and winhighlight get stripped by plugins that leave the
          -- global at Vim's default, so name them alongside whatever `opts` declares
          local owned = {foldcolumn = true, winhighlight = true, ${
          lib.concatMapStringsSep ", " (name: "${name} = true") (builtins.attrNames config.opts)
        }}
          local reset = {}
          for name, info in pairs(vim.api.nvim_get_all_options_info()) do
            if
              info.scope == "win"
              and not info.global_local
              and not ft_owned[name]
              -- a non-default global was set deliberately, by `opts` or a plugin
              and (owned[name] or vim.api.nvim_get_option_value(name, {scope = "global"}) ~= info.default)
            then
              reset[#reset + 1] = name
            end
          end
          -- a picker or explorer pushes a file into a window while its own stays
          -- focused, so the window that took the buffer is often not the current one
          for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
            -- floats, diffs (see git.nix) and picker previews own their own look
            local styled = vim.api.nvim_win_get_config(win).relative ~= ""
              or vim.wo[win].diff
              or vim.w[win].snacks_picker_preview
            if not styled then
              for _, name in ipairs(reset) do
                -- nil drops the local value back to the global, not to Vim's default
                vim.api.nvim_set_option_value(name, nil, {win = win, scope = "local"})
              end
            end
          end
        end
      '';
    }
  ];
}
