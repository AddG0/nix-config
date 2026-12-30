{pkgs, ...}: {
  extensions = [
    pkgs.vscode-marketplace.theqtcompany.qt-core
    pkgs.vscode-marketplace.theqtcompany.qt-qml
  ];
  userSettings = {
    # Point qmlls, the QML language server, at the binary from qtdeclarative in the nix store.
    "qt-qml.qmlls.customExePath" = "${pkgs.qt6.qtdeclarative}/bin/qmlls";
    "qt-qml.doNotAskForQmllsDownload" = true;
    # qt-core's kit-finder wizards are irrelevant when only editing QML.
    "qt-core.doNotAskForDefaultQtInstallationRoot" = true;
    "qt-core.doNotAskForVCPKG" = true;

    # Edit .qrc (Qt resource lists) in qt-core's editor, but as plain text under git schemes so blame/diff stays readable.
    "workbench.editorAssociations" = {
      "*.qrc" = "qt-core.qrcEditor";
      "{git,gitlens,chat-editing-snapshot-text-model,copilot,git-graph,git-graph-3}:/**/*.qrc" = "default";
    };
  };
}
