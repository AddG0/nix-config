# The process-compose theme this module renders from the stylix scheme.
{
  harness,
  lib,
  ...
}: let
  rendered =
    harness.files
    (harness.eval [
      ../.
      {
        options.lib = lib.mkOption {type = lib.types.attrsOf lib.types.anything;};
        config.lib = {
          stylix.colors.withHashtag = lib.genAttrs (map (n: "base0${n}") ["0" "1" "2" "3" "4" "5" "6" "7" "8" "9" "A" "B" "C" "D" "E" "F"]) (name: "#${name}");
          palette.muted = {
            ui = "#muted-ui";
            text = "#muted-text";
          };
        };
      }
    ]).xdg.configFile;
in
  harness.check "process-compose-files" ''
    ${rendered.jq "process-compose colors come from the stylix palette" "process-compose/theme.yaml" ".style.body | .bgColor == \"#base00\" and .fgColor == \"#base05\" and .secondaryTextColor == \"#base0E\""}
    ${rendered.jq "process-compose borders and pending processes take the muted tones" "process-compose/theme.yaml" ".style | .body.borderColor == \"#muted-ui\" and .proc_table.fgPending == \"#muted-text\""}
    ${rendered.contains "process-compose loads the rendered theme" "process-compose/settings.yaml" ["theme: Custom Style"]}
  ''
