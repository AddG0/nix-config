{
  config,
  lib,
  ...
}:
lib.mkIf config.languages.python.enable {
  plugins = {
    lsp.servers.basedpyright.enable = true; # type checking
    lsp.servers.ruff.enable = true; # linting
    conform-nvim.settings.formatters_by_ft.python = ["ruff_format"];
    dap-python.enable = true; # debugging; defaults to a python3 with debugpy
    neotest.adapters.python.enable = true; # pytest/unittest runner (framework: ../testing.nix)
  };
}
