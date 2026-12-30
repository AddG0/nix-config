# Tiltfile support in nvim; Tilt runs local Kubernetes dev environments, configured in Starlark.
{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.languages.tiltfile.enable {
  # nvim has no Tiltfile detection; highlight it as Starlark, started by hand because nixvim's highlight autocmd skips filetypes it has no parser for.
  extraConfigLua = ''
    vim.filetype.add({
      extension = { tilt = "tiltfile" },
      filename = { Tiltfile = "tiltfile" },
      pattern = {
        ["Tiltfile%..*"] = "tiltfile",
        [".*%.[tT]iltfile"] = "tiltfile",
      },
    })
    vim.treesitter.language.register("starlark", "tiltfile")
    vim.api.nvim_create_autocmd("FileType", {
      pattern = "tiltfile",
      callback = function(ev) pcall(vim.treesitter.start, ev.buf, "starlark") end,
    })
  '';

  # Tilt's own LSP (`tilt lsp start`) — Tiltfile-aware completion for builtins.
  plugins.lsp.servers.tilt_ls = {
    enable = true;
    package = pkgs.tilt;
  };
}
