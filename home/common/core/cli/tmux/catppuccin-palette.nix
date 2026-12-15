# The catppuccin plugin's @thm_* colors from the stylix scheme, as tmux lines to run before it loads; it only fills roles still unset.
{
  config,
  lib,
}: let
  c = config.lib.stylix.colors.withHashtag;
  m = config.lib.palette.muted;
  roles = {
    bg = c.base00;
    # Text on accent pills; base00 stays the darkest tone in any dark scheme.
    crust = c.base00;
    mantle = c.base01;
    surface_0 = c.base02;
    surface_1 = c.base03;
    surface_2 = c.base04;
    overlay_0 = m.ui;
    overlay_1 = m.ui;
    overlay_2 = m.text;
    subtext_0 = m.text;
    subtext_1 = m.text;
    fg = c.base05;
    rosewater = c.base06;
    lavender = c.base07;
    red = c.base08;
    maroon = c.base08;
    peach = c.base09;
    yellow = c.base0A;
    green = c.base0B;
    teal = c.base0C;
    sky = c.base0C;
    blue = c.base0D;
    sapphire = c.base0D;
    mauve = c.base0E;
    flamingo = c.base0F;
    pink = c.base0F;
  };
in
  lib.concatStrings (lib.mapAttrsToList (role: color: ''
      set -g @thm_${role} "${color}"
    '')
    roles)
