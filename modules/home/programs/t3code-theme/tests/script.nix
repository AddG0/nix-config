# Runs the real boot script against a localStorage stub.
{
  pkgs,
  lib,
  ...
}: let
  themeId = "stylix";

  bootScript = import ../boot-script.nix {
    inherit pkgs;
    theme = {
      id = themeId;
      label = "Stylix";
      appearance = "dark";
      colors = {
        canvas = "#1e1e2e";
        text = "#cdd6f4";
        accent = "#89b4fa";
      };
    };
  };
in
  pkgs.runCommand "t3code-boot-script" {
    nativeBuildInputs = [pkgs.nodejs];
  } ''
    node ${./boot-script-test.mjs} ${lib.escapeShellArg bootScript} ${themeId} | tee $out
  ''
