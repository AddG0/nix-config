# VS Code's HTML/CSS/JSON/ESLint language servers: 4.10.0 mixes require() with import.meta, so Node >= 22 loads it as ESM and require() dies; rewrite it back to plain CJS.
_: _final: prev: {
  vscode-langservers-extracted = prev.vscode-langservers-extracted.overrideAttrs (old: {
    postInstall =
      (old.postInstall or "")
      + ''
        find "$out" -type f -name '*.js' -path '*-language-server/*' \
          -exec sed -i 's/import\.meta\.url/__filename/g; s/import\.meta\.dirname/__dirname/g' {} +
      '';
  });
}
