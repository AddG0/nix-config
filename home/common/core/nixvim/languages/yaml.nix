{
  config,
  lib,
  ...
}:
lib.mkIf config.languages.yaml.enable {
  # yamlls gets its schemas from SchemaStore.nvim (../lsp.nix).
  plugins.lsp.servers.yamlls.enable = true;
  plugins.lint.lintersByFt.yaml = ["yamllint"];
}
