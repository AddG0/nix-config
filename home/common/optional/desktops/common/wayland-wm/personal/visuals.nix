# Hyprland visuals: Material Design 3 with Liquid Glass; mkForce beats _common/settings.nix gaps and stylix's base16 colour picks.
{
  lib,
  config,
  ...
}: let
  c = config.lib.stylix.colors;
  # Bare hex for hyprland's rgba(); assumes the scheme ramps upward base02→04 (base01 is darker than base00).
  surfaceContainer = c.base02;
  outline = c.base04;
  outlineVariant = c.base03;
  onSurface = c.base05;
  onSurfaceVariant = lib.removePrefix "#" config.lib.palette.muted.text; # base04 is 2.46:1 — too dim for text
  primary = c.base0D;
  error = c.base08;
  tertiary = c.base0A;
  sans = config.stylix.fonts.sansSerif.name;
  # Same stylix size as the bar, so hy3 tab labels match the system chrome.
  desktopFontSize = config.stylix.fonts.sizes.desktop;
  windowRounding = 14;
  barRadius = 20;
  barPadding = 8;
  # Deciseconds, a step under M3's touch-oriented 200/300/400 scale so motion doesn't read as lag.
  short = 1; # 100ms
  medium = 1; # 100ms
  long = 3; # 300ms
  edgeGap = 8;

  bezier = name: points: {
    _args = [
      name
      {
        type = "bezier";
        inherit points;
      }
    ];
  };
  animate = leaf: speed: curve: {
    inherit leaf speed;
    enabled = true;
    bezier = curve;
  };
in {
  wayland.windowManager.hyprland.settings = {
    config.general = {
      border_size = 1;
      gaps_in = lib.mkForce 4;
      gaps_out = lib.mkForce edgeGap;
      # Lit from above: a light top edge fading into the accent.
      "col.active_border" = lib.mkForce {
        colors = ["rgba(${onSurface}66)" "rgba(${primary}33)"];
        angle = 90;
      };
      "col.inactive_border" = lib.mkForce "rgba(${onSurface}0d)";
    };

    config.decoration = {
      rounding = windowRounding;
      rounding_power = 2.0;
      active_opacity = 1.0;
      inactive_opacity = 1.0;
      fullscreen_opacity = 1.0;

      # render_power 2's quick falloff keeps the shadow attached to the edge.
      shadow = {
        enabled = true;
        range = 30;
        render_power = 2;
        offset = "0 8";
        color = lib.mkForce "rgba(00000099)";
        color_inactive = "rgba(00000026)";
        scale = 0.97;
      };

      # M3's 32% scrim; with blur off nothing else separates the special workspace from the one behind.
      dim_special = 0.32;

      # Tuned for 30% glass; recheck brightness against opacity.applications before turning blur back on.
      blur = {
        # Off: on three 4K monitors it kept Hyprland near 77% of the GPU and dropped VR frames (docs/work/desktop-gpu-cost/research.md).
        enabled = false;
        size = 10;
        passes = 4;
        noise = 0.02;
        contrast = 0.9;
        brightness = 0.35;
        vibrancy = 0.15;
        popups = false;
        # One frost behind the special workspace; its windows skip their own blur so they don't darken it twice.
        special = true;
      };
    };

    # Special-workspace windows stay glass, so an accent rim marks them as the layer above.
    window_rule = [
      {
        match.workspace = "s[true]";
        no_blur = true;
        border_color = "rgba(${primary}cc) rgba(${primary}33) 90deg rgba(${primary}66) rgba(${primary}1a) 90deg";
      }
    ];

    # hy3's tabbed groups.
    config.plugin.hy3.tabs = {
      # radius == height/2 gives M3 "full" shape.
      height = 32;
      padding = 6;
      radius = 16;
      border_width = 1;
      render_text = true;
      text_center = true;
      # M3 label-large is Medium (500).
      text_font = "${sans} Medium";
      text_height = desktopFontSize;
      # text_padding is left-padding only (no-op with text_center = true).

      # Reads as a header attached to the group, not a popup.
      from_top = true;

      blur = false;
      opacity = 1.0;

      colors = {
        active = "rgba(${primary}33)";
        active_border = "rgba(${primary}ff)";
        active_text = "rgba(${primary}ff)";

        active_alt_monitor = "rgba(${primary}1a)";
        active_alt_monitor_border = "rgba(${outline}ff)";
        active_alt_monitor_text = "rgba(${onSurface}ff)";

        # hy3 "focused" = group has focus but this tab isn't the active one.
        focused = "rgba(${primary}1a)";
        focused_border = "rgba(${outline}ff)";
        focused_text = "rgba(${onSurface}ff)";

        inactive = "rgba(${surfaceContainer}ff)";
        inactive_border = "rgba(${outlineVariant}ff)";
        inactive_text = "rgba(${onSurfaceVariant}ff)";

        # The one role that breaks the accent pattern — urgency must read instantly.
        urgent = "rgba(${error}ff)";
        urgent_border = "rgba(${error}ff)";
        urgent_text = "rgba(${c.base00}ff)";

        # Set by hy3:locktab; tertiary keeps "pinned" distinct from selected/urgent.
        locked = "rgba(${tertiary}33)";
        locked_border = "rgba(${tertiary}ff)";
        locked_text = "rgba(${tertiary}ff)";
      };
    };

    config.misc = {
      animate_manual_resizes = true;
      animate_mouse_windowdragging = false;
      # Hides the terminal while a GUI app it launched is open.
      enable_swallow = true;
      swallow_regex = "^(ghostty|kitty|Alacritty|foot|wezterm)$";
      # Un-fullscreen then focus; the default stacking feels broken.
      on_focus_under_fullscreen = 2;
      # Attention requests become an urgency hint instead of stealing focus.
      focus_on_activate = false;
      # Hides the flash before wpaperd loads; mkForce because stylix sets the same value.
      background_color = lib.mkForce "0xff${c.base00}";
    };

    # Three-finger workspace swipe; inert without a touchpad.
    gesture = [
      {
        fingers = 3;
        direction = "horizontal";
        action = "workspace";
      }
    ];
    config.gestures = {
      # ~400px feels right; 300 is too sensitive, 500+ is sluggish.
      workspace_swipe_distance = 400;
      # Assumes natural scroll; a host without it should override this.
      workspace_swipe_invert = true;
      # Lower = flicks more reliable; 30 (default) is sluggish.
      workspace_swipe_min_speed_to_force = 15;
      # Past halfway commits, otherwise springs back.
      workspace_swipe_cancel_ratio = 0.5;
      workspace_swipe_create_new = false;
      # Keep swiping past first workspace without snapping.
      workspace_swipe_forever = true;
      workspace_swipe_direction_lock = true;
      # Dispatcher order can be non-monotonic; real indices keep 1→2→3 linear.
      workspace_swipe_use_r = true;
    };

    config.animations.enabled = true;

    # M3's enter/exit easing split is what reads as Material.
    curve = lib.mapAttrsToList bezier {
      emphasized = [[0.2 0] [0 1]];
      emphasizedDecelerate = [[0.05 0.7] [0.1 1]];
      emphasizedAccelerate = [[0.3 0] [0.8 0.15]];
    };

    # Retune speed via the short/medium/long tokens, not these lines.
    animation = [
      (animate "windows" medium "emphasizedDecelerate" // {style = "popin 92%";})
      (animate "windowsOut" short "emphasizedAccelerate" // {style = "popin 92%";})
      (animate "fadeIn" medium "emphasizedDecelerate")
      (animate "fadeOut" short "emphasizedAccelerate")
      # Focus-transition events.
      (animate "fadeSwitch" short "emphasized")
      (animate "fadeShadow" medium "emphasized")
      (animate "fadeDim" short "emphasized")
      (animate "workspaces" medium "emphasized" // {style = "slidefade 20%";})
      # The full-height entrance reads better slower; the exit stays short.
      (animate "specialWorkspaceIn" long "emphasizedDecelerate" // {style = "slidefadevert -100%";})
      (animate "specialWorkspaceOut" short "emphasizedAccelerate" // {style = "slidefadevert -100%";})
      (animate "layersIn" medium "emphasizedDecelerate" // {style = "slide";})
      (animate "layersOut" short "emphasizedAccelerate" // {style = "slide";})
      (animate "fadeLayersIn" short "emphasizedDecelerate")
      (animate "fadeLayersOut" short "emphasizedAccelerate")
      (animate "border" short "emphasized")
    ];
  };

  # stylix maps this to base04 — 2.46:1 as label text. The muted tone is 7.37:1.
  programs.noctalia.customPalettes.stylix.dark.mOnSurfaceVariant =
    lib.mkForce config.lib.palette.muted.text;

  # Noctalia shape/layout; colors and fonts come from stylix's noctalia target.
  programs.noctalia.settings = {
    shell = {
      shadow.direction = "down";
      # Panels float over apps, so they follow stylix's popup opacity rather than the bar's.
      panel.transparency_mode =
        if config.stylix.opacity.popups < 1
        then "glass"
        else "solid";
    };

    bar.main = {
      margin_ends = 180; # Floating island rather than edge-to-edge.
      margin_edge = 0; # Touching the top edge makes noctalia flare concave corners into it.
      radius = barRadius;
      thickness = 40;
      capsule = true;
      capsule_fill = "surface_container"; # Distinct from the bar so groups read as islands.
      capsule_opacity = 0.6;
      capsule_radius = barRadius - barPadding; # concentric with the bar's corners
      border_width = 0; # Elevation does the framing, not a border.
      # Tinted glass: noctalia blurs via ext-background-effect.
      background_opacity = config.stylix.opacity.desktop;
      compositor_blur = true;
      widget_spacing = 6;
      padding = barPadding;
      shadow = true;
    };

    notification = {
      border_color = "primary"; # Critical toasts switch to the error color on their own.
      border_width = 2;
      colorize_icons = true;
    };
  };

  # Hyprlock styling lives in ./hyprlock.nix.
}
