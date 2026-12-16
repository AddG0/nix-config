# The comms apps' theme preload: the stylesheet goes in as a user-origin sheet, unchanged, in a script that parses.
{
  harness,
  lib,
  pkgs,
  ...
}: let
  colors.withHashtag = lib.genAttrs (map (n: "base0${n}") ["0" "1" "2" "3" "4" "5" "6" "7" "8" "9" "A" "B" "C" "D" "E" "F"]) (name: "#${name}");
  inherit (import ../_theme-preload.nix {inherit pkgs lib colors;}) cssVariables themePreload;
  css = ''.pane { background: #base00 !important; content: "quoted"; }'';
  preload = themePreload {
    name = "fixture";
    inherit css;
  };
in
  harness.check "comms-theme-preload-files" ''
    ${harness.paths.contains "The preload injects the stylesheet as a user-origin sheet" preload [''{cssOrigin: "user"}'']}
    ${harness.paths.contains "The preload carries the stylesheet unchanged" preload [(builtins.toJSON css)]}
    ${lib.getExe pkgs.nodejs} --check ${preload} || { echo "FAIL the preload is not valid JavaScript" >&2; exit 1; }
    ${harness.values {
      "test token maps become important custom properties under the selector" = {
        expr = cssVariables ".app" {
          surface = "#base00";
          text = "#base05";
        };
        expected = ".app {\n  --surface: #base00 !important;\n  --text: #base05 !important;\n}\n";
      };
    }}
  ''
