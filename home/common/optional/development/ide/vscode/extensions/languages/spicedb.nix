{pkgs, ...}: {
  extensions = [
    # SpiceDB schema (`.zed`, `.zed.yaml`): highlighting, diagnostics and formatting via `spicedb lsp`
    pkgs.vscode-marketplace.authzed.spicedb-vscode
  ];
  userSettings = {
    "spicedb.binaryPath" = "${pkgs.spicedb}/bin/spicedb";
    "material-icon-theme.files.associations"."*.zed" = "database";
  };
}
