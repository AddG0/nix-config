# Material Design 3 lock screen styling (enable and bind live in ../idle-lock); OLED hosts get a minimal lock so static elements don't burn in.
{
  lib,
  config,
  ...
}: let
  c = config.lib.stylix.colors;
  shadowColor = "rgba(00000066)";
  # Surfaces start at base02: base01 is darker than base00.
  surfaceContainer = c.base02;
  surfaceContainerHigh = c.base03;
  outline = c.base04;
  onSurfaceVariant = lib.removePrefix "#" config.lib.palette.muted.text; # base04 is 2.46:1, too dim for text
  sans = config.stylix.fonts.sansSerif.name;
  hostHasOled = lib.any (m: m.oled) config.display.monitors;
  enabledMonitors = lib.filter (m: m.enabled) config.display.monitors;

  # Other modules override an output's background via `programs.hyprlock.backgroundOverrides`.
  overrides = config.programs.hyprlock.backgroundOverrides;

  defaultBg = m: {
    monitor = m.output;
    path = "screenshot";
    blur_passes = 4;
    blur_size = 8;
    brightness = 0.6;
    contrast = 0.85;
    vibrancy = 0.25;
    vibrancy_darkness = 0.0;
  };

  # Overrides replace the default block: `path` next to `color` would confuse hyprlock.
  bgForMonitor = m:
    if overrides ? ${m.output}
    then {monitor = m.output;} // overrides.${m.output}
    else defaultBg m;
in {
  programs.hyprlock.settings = {
    general = {
      ignore_empty_input = true;
      immediate_render = true; # No flash of unstyled lock at start
      hide_cursor = true; # Reveal on movement only
    };

    # The slow fadeIn keeps the lock from popping in; deliberately 500ms (5 deciseconds), slower than the desktop's.
    animations = {
      enabled = true;
      bezier = [
        "emphasized, 0.2, 0, 0, 1"
        "emphasizedDecelerate, 0.05, 0.7, 0.1, 1"
      ];
      animation = [
        "fadeIn, 1, 5, emphasizedDecelerate"
        "fadeOut, 1, 6, emphasizedDecelerate"
        "inputFieldColors, 1, 2, emphasized"
        "inputFieldFade, 1, 4, emphasizedDecelerate"
        "inputFieldWidth, 1, 4, emphasizedDecelerate"
        "inputFieldDots, 1, 2, emphasized"
      ];
    };

    # Silent no-op without fprintd or a reader (hyprlock PR #514).
    auth.fingerprint = {
      enabled = true;
      ready_message = "Scan finger";
      present_message = "Scanning…";
    };

    # mkForce: stylix's hyprlock target sets a single background.
    background = lib.mkForce (
      if enabledMonitors == []
      then [
        {
          path = "screenshot";
          blur_passes = 4;
          blur_size = 8;
          brightness = 0.6;
          contrast = 0.85;
          vibrancy = 0.25;
          vibrancy_darkness = 0.0;
        }
      ]
      else map bgForMonitor enabledMonitors
    );

    # M3 dialog card behind the avatar, greeting and input.
    shape = lib.mkIf (!hostHasOled) [
      {
        size = "380, 264";
        color = "rgba(${surfaceContainer}ff)";
        rounding = 28;
        border_size = 0;
        position = "0, -132";
        halign = "center";
        valign = "center";
        zindex = -1;
        shadow_passes = 3;
        shadow_size = 6;
        shadow_color = shadowColor;
        shadow_boost = 1.0;
      }
    ];

    label = lib.mkIf (!hostHasOled) (
      [
        # Light at 140px carries the visual mass of a regular face at half the size.
        {
          text = ''cmd[update:1000] date +"%I:%M"'';
          color = "rgba(${c.base05}ff)";
          font_size = 140;
          font_family = "${sans} Light";
          position = "0, 220";
          halign = "center";
          valign = "center";
          # Subtle lift, not glow — shadow_boost > 1.2 reads gamer.
          shadow_passes = 2;
          shadow_size = 4;
          shadow_color = shadowColor;
          shadow_boost = 1.0;
        }
        # Medium weight for hierarchy against the light clock above.
        {
          text = ''cmd[update:60000] date +"%A, %B %-d"'';
          color = "rgba(${onSurfaceVariant}ff)";
          font_size = 24;
          font_family = "${sans} Medium";
          position = "0, 110";
          halign = "center";
          valign = "center";
        }
        {
          text = "Hi, $USER";
          color = "rgba(${c.base05}ff)";
          font_size = 16;
          # Title weight to hold against the 96px avatar.
          font_family = "${sans} Medium";
          position = "0, -146";
          halign = "center";
          valign = "center";
        }
        # Fingerprint prompt — only shows text when fprintd is active.
        {
          text = "$FPRINTPROMPT";
          color = "rgba(${onSurfaceVariant}ff)";
          font_size = 12;
          font_family = "${sans}";
          # Clears the card's bottom edge (y=-264) by the 24px the interior uses.
          position = "0, -296";
          halign = "center";
          valign = "center";
        }
      ]
      # Laptop-only; globs BAT* so any battery naming works.
      ++ lib.optionals (config.hostSpec.hostType == "laptop") [
        {
          text = ''cmd[update:30000] echo "  $(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1)%"'';
          color = "rgba(${onSurfaceVariant}ff)";
          font_size = 14;
          font_family = "${sans}";
          position = "-24, 24";
          halign = "right";
          valign = "bottom";
        }
      ]
    );

    # User avatar — round circle above the greeting.
    image = lib.mkIf (!hostHasOled) [
      {
        path = "/var/lib/AccountsService/icons/${config.home.username}";
        size = 96;
        rounding = -1; # -1 = perfect circle
        position = "0, -72";
        halign = "center";
        valign = "center";
        shadow_passes = 2;
        shadow_size = 5;
        shadow_color = shadowColor;
      }
    ];

    # OLED: no placeholder and fade_on_empty, so only the password dots light up.
    input-field = lib.mkForce [
      ({
          size = "320, 52";
          outline_thickness = 2;
          dots_size = 0.22;
          dots_spacing = 0.4;
          dots_center = true;
          dots_rounding = -1;
          outer_color = "rgba(${outline}ff)"; # M3 outline
          inner_color = "rgba(${surfaceContainerHigh}ff)";
          font_color = "rgba(${c.base05}ff)";
          font_family = "${sans}";
          check_color = "rgba(${c.base0D}ff)"; # primary, while checking
          fail_color = "rgba(${c.base08}ff)";
          fail_text = "$FAIL ($ATTEMPTS)";
          capslock_color = "rgba(${c.base0A}ff)"; # tertiary
          rounding = 26; # Half of height — M3 full shape, like a search bar
          shadow_passes = 1;
          shadow_size = 4;
          shadow_color = shadowColor;
          halign = "center";
          valign = "center";
        }
        // (
          if hostHasOled
          then {
            position = "0, 0"; # Centered — no labels above/below to anchor to
            fade_on_empty = true;
            fade_timeout = 2000;
            placeholder_text = "";
          }
          else {
            position = "0, -213";
            fade_on_empty = false;
            placeholder_text = "Enter password";
          }
        ))
    ];
  };
}
