# Styled code screenshots of a visual selection: <leader>cy to clipboard, <leader>cY to a file.
{
  pkgs,
  lib,
  fonts,
  ...
}: {
  extraPlugins = [pkgs.vimPlugins.codesnap-nvim];

  # codesnap's catch-all cpath entry would shadow blink's Rust fuzzy lib, silently dropping blink to its slow Lua matcher; load it before setup.
  extraConfigLuaPre = ''
    pcall(require, "blink.cmp.fuzzy.rust")
  '';

  # Linux-only so the aarch64-darwin standalone build still evals.
  extraPackages = lib.optionals pkgs.stdenv.hostPlatform.isLinux [pkgs.wl-clipboard];

  extraConfigLua = ''
    require("codesnap").setup({
      show_workspace = false,
      snapshot_config = {
        window = { margin = { x = 24, y = 24 } },
        watermark = { content = "" },
        code_config = {
          font_family = "${fonts.monospace.name}",
          breadcrumbs = { enable = true, separator = "/" },
        },
        -- ray.so "Breeze" gradient (pink → purple) — matches the VSCode CodeSnap config.
        background = {
          start = { x = 0, y = 0 },
          ["end"] = { x = "max", y = "max" },
          stops = {
            { position = 0, color = "#cf2f98" },
            { position = 1, color = "#6a3dec" },
          },
        },
      },
    })
  '';

  keymaps = [
    {
      mode = "x";
      key = "<leader>cy";
      # :CodeSnap's arboard copy dies with nvim and on any clipboard reader's EPIPE.
      action =
        if pkgs.stdenv.hostPlatform.isLinux
        then {
          __raw = ''
            function()
              -- get_config reads the '< '> marks, which are only set on leaving visual mode.
              vim.cmd("normal! \27")
              local png = vim.fn.tempname() .. ".png"
              require("codesnap.module").load_generator().save(png, require("codesnap.config").get_config())
              -- detach so wl-copy's server outlives nvim; no pipes, or wait() blocks until it exits.
              local res = vim.system({ "wl-copy", "--type", "image/png" }, {
                stdin = vim.fn.readblob(png), detach = true, stdout = false, stderr = false,
              }):wait()
              os.remove(png)
              if res.code ~= 0 then
                return vim.notify("codesnap: wl-copy exited " .. res.code, vim.log.levels.ERROR)
              end
              vim.notify("Code screenshot copied to clipboard")
            end
          '';
        }
        else "<cmd>CodeSnap<cr>";
      options.desc = "Code screenshot → clipboard";
    }
    {
      # :CodeSnapSave ignores the configured default and needs an explicit .png path.
      mode = "x";
      key = "<leader>cY";
      action.__raw = ''
        function()
          local dir = require("codesnap.utils.path").get_default_save_path()
          vim.fn.mkdir(dir, "p")
          -- project name = git root basename, else cwd basename
          local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
          local project = vim.fn.fnamemodify(root, ":t")
          require("codesnap").save(dir .. "/codesnap-" .. project .. "-" .. os.date("%Y%m%d-%H%M%S") .. ".png")
        end
      '';
      options.desc = "Code screenshot → file";
    }
  ];
}
