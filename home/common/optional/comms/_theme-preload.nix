# Stylix theming for the Electron comms apps: their token map as CSS, and the preload script that applies it.
{
  pkgs,
  lib,
  colors,
}: {
  cssVariables = selector: tokens: "${selector} {\n${lib.concatStrings (lib.mapAttrsToList (k: v: "  --${k}: ${v} !important;\n") tokens)}}\n";

  # A user-origin `!important` sheet outranks every author rule, including the app's own `!important` ones and styles injected later.
  # inlineFills selects elements the app colours inline, which recolor retints in place.
  themePreload = {
    name,
    css,
    inlineFills ? null,
  }:
    pkgs.writeText "${name}-stylix-theme.js" ''

      ;{
        const {webFrame} = require("electron");
        webFrame.insertCSS(${builtins.toJSON css}, {cssOrigin: "user"});
        let key;
        ${import ./_recolor.nix {inherit lib colors;}} (css) => {
          if (key) webFrame.removeInsertedCSS(key);
          key = webFrame.insertCSS(css);
        }${lib.optionalString (inlineFills != null) ", ${builtins.toJSON inlineFills}"});
      }
    '';
}
