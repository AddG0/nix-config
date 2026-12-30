# The extension caches under its read-only extensionUri and chmods its binary; redirect to globalStorageUri and drop the chmod, as nixpkgs' is already +x.
_: _final: prev: {
  vscode-marketplace =
    prev.vscode-marketplace
    // {
      josevseb =
        prev.vscode-marketplace.josevseb
        // {
          google-java-format-for-vs-code = prev.vscode-marketplace.josevseb.google-java-format-for-vs-code.overrideAttrs (old: {
            postInstall =
              (old.postInstall or "")
              + ''
                extJs="$out/share/vscode/extensions/josevseb.google-java-format-for-vs-code/dist/extension.js"
                sed -i 's/\.extensionUri/\.globalStorageUri/g' "$extJs"
                sed -i -E 's|\(0,[A-Za-z_$0-9]+\.execFileSync\)\("chmod",\[[^]]*\],\{[^}]*\}\)|null|g' "$extJs"
              '';
          });
        };
    };
}
