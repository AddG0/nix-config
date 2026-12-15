{
  config,
  lib,
  ...
}: let
  c = config.lib.stylix.colors.withHashtag;
  muted = config.lib.palette.muted;
in {
  xdg.configFile = {
    # Roles follow catppuccin's process-compose theme, recolored from the stylix scheme.
    "process-compose/theme.yaml".text = lib.generators.toYAML {} {
      style = {
        name = "Stylix";
        body = {
          fgColor = c.base05;
          bgColor = c.base00;
          secondaryTextColor = c.base0E;
          tertiaryTextColor = c.base0E;
          borderColor = muted.ui;
        };
        stat_table = {
          keyFgColor = c.base0E;
          valueFgColor = c.base05;
          logoColor = c.base0E;
        };
        proc_table = {
          fgColor = c.base05;
          fgWarning = c.base09;
          fgPending = muted.text;
          fgCompleted = c.base0B;
          fgError = c.base08;
          headerFgColor = c.base0E;
        };
        help = {
          fgColor = c.base05;
          keyColor = c.base0E;
          hlColor = c.base03;
          categoryFgColor = c.base0F;
        };
        dialog = {
          fgColor = c.base0F;
          bgColor = c.base0E;
          buttonFgColor = c.base00;
          buttonBgColor = c.base0E;
          buttonFocusFgColor = c.base00;
          buttonFocusBgColor = c.base0E;
          labelFgColor = c.base06;
          fieldFgColor = c.base05;
          # Not base04: some schemes make it a text tone.
          fieldBgColor = c.base03;
        };
      };
    };
    # This is required to read the theme.yaml file
    "process-compose/settings.yaml".text = "theme: Custom Style";
  };
}
