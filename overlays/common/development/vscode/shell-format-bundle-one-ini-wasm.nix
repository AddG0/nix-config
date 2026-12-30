# shell-format 7.2.8 ships without one_ini_bg.wasm, so VS Code says "There is no formatter for shellscript" (foxundermoon/vs-shell-format#396).
_: _final: prev: {
  vscode-marketplace =
    prev.vscode-marketplace
    // {
      foxundermoon =
        prev.vscode-marketplace.foxundermoon
        // {
          shell-format = prev.vscode-marketplace.foxundermoon.shell-format.overrideAttrs (old: {
            postInstall =
              (old.postInstall or "")
              + ''
                cp ${prev.fetchurl {
                  url = "https://unpkg.com/@one-ini/wasm@0.1.1/one_ini_bg.wasm";
                  sha256 = "0w5242acw54ykf7xyfrf1z1yzwgbf9mf9gz450p71rhcqkxrmby5";
                }} $out/share/vscode/extensions/foxundermoon.shell-format/dist/one_ini_bg.wasm
              '';
          });
        };
    };
}
