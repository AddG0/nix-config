# What the rest of nvim builds on: the clipboard and the leader key.
{
  clipboard.register = "unnamedplus"; # yank and paste use the system clipboard

  # OSC 52 copies through the terminal, even over SSH; pasting with it makes Ghostty prompt, so paste from nvim's own register.
  extraConfigLua = ''
    local osc52 = require("vim.ui.clipboard.osc52")
    local function paste()
      return vim.split(vim.fn.getreg('"'), "\n")
    end
    vim.g.clipboard = {
      name = "OSC 52 (copy-only)",
      copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
      paste = { ["+"] = paste, ["*"] = paste },
    }
  '';

  # mapleader is read when a mapping is defined, so set it before the keymap modules.
  globals.mapleader = " ";
}
