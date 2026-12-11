# WayVR's colors from stylix, with roles assigned as in WayVR's built-in Catppuccin palette.
{config, ...}: let
  c = config.lib.stylix.colors.withHashtag;
  name = "stylix.json";
in {
  xdg.configFile = {
    "wayvr/palettes/${name}".text = builtins.toJSON {
      primary = c.base0E;
      on_primary = c.base01;
      secondary = c.base09;
      on_secondary = c.base01;
      tertiary = c.base0C;
      on_tertiary = c.base01;
      danger = c.base08;
      on_danger = c.base01;
      background = c.base00;
      on_background = c.base05;
      background_variant = c.base02;
      on_background_variant = c.base07;
      background_contrast = c.base01;
      on_background_contrast = c.base05;
      outline = c.base04;
      shadow = c.base01;
      highlight = c.base06;
    };

    # Sorts after the dashboard's zz-saved-config.json5, which saves every setting and would otherwise override this.
    "wayvr/conf.d/zzz-nix-palette.json".text = builtins.toJSON {color_palette = name;};
  };
}
