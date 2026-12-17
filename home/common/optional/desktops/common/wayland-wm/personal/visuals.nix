# Hyprland visual config — Material Design 3 with Apple's Liquid Glass.
#
# Design pillars:
#   1. Depth from a heavy shadow and a light top rim; app backgrounds are clear glass over a darkened blur.
#   2. Concentric corners: an inner radius is its parent's minus the padding between them.
#   3. State is carried by the primary accent, not a neutral tint.
#   4. Enter decelerates, exit accelerates. The asymmetry is the spec.
#
# mkForce calls below override two upstream sources:
#   - hyprland/_common/settings.nix sets gaps_in / gaps_out to 5/10
#   - stylix's hyprland target auto-themes col.active_border,
#     col.inactive_border, decoration.shadow.color, and background_color
#     from base16; the roles we want don't match its base0D/base03/base00 picks.
{
  lib,
  config,
  ...
}: let
  c = config.lib.stylix.colors;
  # M3 colour roles on base16, bare hex for hyprland's rgba(). Catppuccin's
  # ramp is base02/03/04 (surface0/1/2) — base01 is `mantle`, darker than
  # base00. Check a new scheme ramps upward before reusing these.
  surfaceContainer = c.base02;
  outline = c.base04;
  outlineVariant = c.base03;
  onSurface = c.base05;
  onSurfaceVariant = lib.removePrefix "#" config.lib.palette.muted.text; # base04 is 2.46:1 — too dim for text
  primary = c.base0D;
  error = c.base08;
  tertiary = c.base0A;
  sans = config.stylix.fonts.sansSerif.name;
  # Stylix-driven desktop text size — same value the bar and notifications use,
  # so hy3 tab labels match the rest of the system chrome.
  desktopFontSize = config.stylix.fonts.sizes.desktop;
  windowRounding = 14;
  barRadius = 20;
  barPadding = 8;
  # Deciseconds (Hyprland's unit), a step under M3's 200/300/400 scale: the
  # spec targets touch, where longer reads as considered rather than as lag.
  short = 1; # 100ms
  medium = 1; # 100ms
  long = 3; # 300ms
  edgeGap = 8;
in {
  wayland.windowManager.hyprland.settings = {
    general = {
      border_size = 1;
      gaps_in = lib.mkForce 4;
      gaps_out = lib.mkForce edgeGap;
      # Lit from above: a light top edge fading into the accent.
      "col.active_border" = lib.mkForce "rgba(${onSurface}66) rgba(${primary}33) 90deg";
      "col.inactive_border" = lib.mkForce "rgba(${onSurface}0d)";
    };

    decoration = {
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
    windowrule = [
      "no_blur on, match:workspace s[true]"
      "border_color rgba(${primary}cc) rgba(${primary}33) 90deg rgba(${primary}66) rgba(${primary}1a) 90deg, match:workspace s[true]"
    ];

    # hy3 tab-group styling (Super+G toggles a tabbed group), shaped as an M3
    # segmented button.
    #
    # Color-key syntax is version-dependent. For hy3 <= 0.54.x (current), the
    # canonical keys are flat dotted at the tabs level:
    #   col.active        col.active.border        col.active.text
    # Master branch moved them under a `colors { ... }` subsection with
    # snake_case names — that syntax is silently ignored on 0.54.x. If you bump
    # hy3 past the rename, swap the keys back to `colors.*`. Verify with
    # `hyprctl getoption plugin:hy3:tabs:col.active.border` — `set: true` means
    # it bound.
    plugin.hy3.tabs = {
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

      # Slide in from above the window — reads as a header attached to the
      # group rather than a popup rising from below the content.
      from_top = true;

      blur = false;
      opacity = 1.0;

      "col.active" = "rgba(${primary}33)";
      "col.active.border" = "rgba(${primary}ff)";
      "col.active.text" = "rgba(${primary}ff)";

      "col.active_alt_monitor" = "rgba(${primary}1a)";
      "col.active_alt_monitor.border" = "rgba(${outline}ff)";
      "col.active_alt_monitor.text" = "rgba(${onSurface}ff)";

      # hy3 "focused" = group has focus but this tab isn't the active one.
      "col.focused" = "rgba(${primary}1a)";
      "col.focused.border" = "rgba(${outline}ff)";
      "col.focused.text" = "rgba(${onSurface}ff)";

      "col.inactive" = "rgba(${surfaceContainer}ff)";
      "col.inactive.border" = "rgba(${outlineVariant}ff)";
      "col.inactive.text" = "rgba(${onSurfaceVariant}ff)";

      # The one role that breaks the accent pattern — urgency must read instantly.
      "col.urgent" = "rgba(${error}ff)";
      "col.urgent.border" = "rgba(${error}ff)";
      "col.urgent.text" = "rgba(${c.base00}ff)";

      # Set by hy3:locktab; tertiary keeps "pinned" distinct from selected/urgent.
      "col.locked" = "rgba(${tertiary}33)";
      "col.locked.border" = "rgba(${tertiary}ff)";
      "col.locked.text" = "rgba(${tertiary}ff)";
    };

    misc = {
      # Animate resize but not drag. Dragging feels native when snappy;
      # resizing benefits from a smooth interpolation.
      animate_manual_resizes = true;
      animate_mouse_windowdragging = false;
      # Terminal hides when it launches a GUI app (e.g. `firefox &` from
      # ghostty hides ghostty until firefox closes). Disable if you launch
      # GUIs from tmux and find this jarring.
      enable_swallow = true;
      swallow_regex = "^(ghostty|kitty|Alacritty|foot|wezterm)$";
      # On focus request while fullscreen: un-fullscreen, then focus. Stacking
      # behavior (default 0) feels broken here.
      # (Renamed from new_window_takes_over_fullscreen in Hyprland 0.50+.)
      on_focus_under_fullscreen = 2;
      # Apps stop yanking focus when they want attention — they get an
      # urgency hint instead. Major quality-of-life win.
      focus_on_activate = false;
      # Solid dark color behind windows. Eliminates the brief flash before
      # wpaperd loads the wallpaper. Tracks stylix base00 so it stays in
      # sync with theme changes — stylix's hyprland target also sets this
      # to rgb(base00), but home-manager flags any redefinition as a
      # conflict, so we mkForce.
      background_color = lib.mkForce "0xff${c.base00}";
    };

    # Three-finger swipe between workspaces. Only triggers if a touchpad is
    # present, so safe to define globally.
    #
    # Hyprland 0.50+ split this into two parts:
    #   - `gesture = N, direction, dispatcher` enables it (replaces the old
    #     `workspace_swipe = true` + `workspace_swipe_fingers = N`).
    #   - `gestures { ... }` block holds the live-swipe tuning knobs.
    gesture = [
      "3, horizontal, workspace"
    ];
    gestures = {
      # ~400px feels right; 300 is too sensitive, 500+ is sluggish.
      workspace_swipe_distance = 400;
      # Assumes natural-scroll touchpads. If a host disables natural scroll
      # system-wide, swipes will feel inverted — override per-host in that case.
      workspace_swipe_invert = true;
      # Lower = flicks more reliable; 30 (default) is sluggish.
      workspace_swipe_min_speed_to_force = 15;
      # Past halfway commits, otherwise springs back.
      workspace_swipe_cancel_ratio = 0.5;
      workspace_swipe_create_new = false;
      # Keep swiping past first workspace without snapping.
      workspace_swipe_forever = true;
      workspace_swipe_direction_lock = true;
      # Use real workspace indices so 1->2->3 feels linear (the
      # underrated knob — dispatcher order can be non-monotonic).
      workspace_swipe_use_r = true;
    };

    animations = {
      enabled = true;
      # M3 easing tokens. The enter/exit split is what reads as Material
      # rather than as generically smooth motion.
      bezier = [
        "emphasized, 0.2, 0, 0, 1"
        "emphasizedDecelerate, 0.05, 0.7, 0.1, 1"
        "emphasizedAccelerate, 0.3, 0, 0.8, 0.15"
      ];
      # Retune speed via the short/medium/long tokens, not these lines.
      animation = [
        "windows, 1, ${toString medium}, emphasizedDecelerate, popin 92%"
        "windowsOut, 1, ${toString short}, emphasizedAccelerate, popin 92%"
        "fadeIn, 1, ${toString medium}, emphasizedDecelerate"
        "fadeOut, 1, ${toString short}, emphasizedAccelerate"
        # Focus-transition events.
        "fadeSwitch, 1, ${toString short}, emphasized"
        "fadeShadow, 1, ${toString medium}, emphasized"
        "fadeDim, 1, ${toString short}, emphasized"
        "workspaces, 1, ${toString medium}, emphasized, slidefade 20%"
        # The full-height entrance reads better slower; the exit stays short.
        "specialWorkspaceIn, 1, ${toString long}, emphasizedDecelerate, slidefadevert -100%"
        "specialWorkspaceOut, 1, ${toString short}, emphasizedAccelerate, slidefadevert -100%"
        "layersIn, 1, ${toString medium}, emphasizedDecelerate, slide"
        "layersOut, 1, ${toString short}, emphasizedAccelerate, slide"
        "fadeLayersIn, 1, ${toString short}, emphasizedDecelerate"
        "fadeLayersOut, 1, ${toString short}, emphasizedAccelerate"
        "border, 1, ${toString short}, emphasized"
      ];
    };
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
      capsule_radius = barRadius - barPadding;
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
