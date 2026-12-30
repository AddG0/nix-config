{
  config,
  lib,
  ...
}:
lib.mkIf config.languages.helm.enable {
  # The helm filetype stops yamlls choking on {{ }} templates.
  plugins = {
    helm.enable = true;
    lsp.servers.helm_ls.enable = true;
  };
}
