# Pins browser picture-in-picture windows to a corner of the monitor on Hyprland, with a toggle.
{
  pkgs,
  lib,
  config,
  ...
}: let
  cfg = config.modules.hyprland.pip;
  hypr = lib.custom.hyprland;

  # With a size enforced, use the literals: `window_w` can resolve to the browser's initial PiP request before `size` applies.
  moveWidth =
    if cfg.respectSourceSize
    then "window_w"
    else toString cfg.size.width;
  moveHeight =
    if cfg.respectSourceSize
    then "window_h"
    else toString cfg.size.height;

  onRight = lib.hasSuffix "right" cfg.corner;
  onTop = lib.hasPrefix "top" cfg.corner;

  # monitor_w/monitor_h make the rule re-resolve per monitor.
  moveExpr = [
    (
      if onRight
      then "monitor_w-${moveWidth}-${toString cfg.margin}"
      else cfg.margin
    )
    (
      if onTop
      then cfg.margin
      else "monitor_h-${moveHeight}-${toString cfg.margin}"
    )
  ];

  # Absolute coords for the toggle's move, over the work area the script reads.
  scriptX =
    if onRight
    then "$((wx+ww-${toString cfg.size.width}-${toString cfg.margin}))"
    else "$((wx+${toString cfg.margin}))";
  scriptY =
    if onTop
    then "$((wy+${toString cfg.margin}))"
    else "$((wy+wh-${toString cfg.size.height}-${toString cfg.margin}))";

  # `override` bypasses inactive_opacity so video stays opaque while unfocused.
  overrideKw = lib.optionalString cfg.opacity.override " override";
  opacity = "${toString cfg.opacity.focused}${overrideKw} ${toString cfg.opacity.unfocused}${overrideKw}";

  # Batch entries for one window; each ends in the batch separator.
  windowDispatch = ''
    window_dispatch() { printf 'dispatch hl.dsp.window.%s({ %s, window = "address:%s" }) ; ' "$1" "$3" "$2"; }
    toggle_pin() { window_dispatch pin "$1" 'action = "toggle"'; }
    toggle_float() { window_dispatch float "$1" 'action = "toggle"'; }
    resize_to() { window_dispatch resize "$1" "x = $2, y = $3"; }
    move_to() { window_dispatch move "$1" "x = $2, y = $3"; }
    move_to_workspace() { window_dispatch move "$1" "workspace = \"$2\", follow = false"; }
  '';

  pip-toggle = pkgs.writeShellScriptBin "hypr-pip-toggle" ''
    set -eu
    PATH="${pkgs.hyprland}/bin:${pkgs.jq}/bin:$PATH"
    ${windowDispatch}

    dir="''${XDG_RUNTIME_DIR:-/tmp}/hypr-pip"
    mkdir -p "$dir"

    read -r addr fl pin fs client x y w h mon < <(
      hyprctl activewindow -j \
        | jq -r '[.address,.floating,.pinned,.fullscreen,.fullscreenClient,.at[0],.at[1],.size[0],.size[1],.monitor]|@tsv'
    )
    case "$addr" in ""|null|0x0) exit 0 ;; esac
    f="$dir/$addr"

    if [ -e "$f" ]; then
      read -r O_fl O_pin O_x O_y O_w O_h < "$f"
      b=""
      [ "$pin" != "$O_pin" ] && b+=$(toggle_pin "$addr")
      [ "$fl"  != "$O_fl"  ] && b+=$(toggle_float "$addr")
      [ "$O_fl" = true ] && b+="$(resize_to "$addr" "$O_w" "$O_h")$(move_to "$addr" "$O_x" "$O_y")"
      [ -n "$b" ] && hyprctl --batch "''${b% ; }"
      rm -f "$f"
    else
      # Fullscreen windows silently reject pin/float/resize — exit first.
      [ "$fs" != 0 ] && hyprctl dispatch "hl.dsp.window.fullscreen_state({ internal = 0, client = $client })"
      # hyprctl's .width/.height are the mode in physical px — transform and
      # scale are not folded in. .reserved is already logical.
      read -r wx wy ww wh < <(
        hyprctl monitors -j | jq -r --argjson i "$mon" '.[]|select(.id==$i)
          | (if (.transform % 2) == 1 then [.height,.width] else [.width,.height] end) as $px
          | .reserved as $r
          | [ .x + $r[0],
              .y + $r[1],
              ($px[0]/.scale|round) - $r[0] - $r[2],
              ($px[1]/.scale|round) - $r[1] - $r[3] ]|@tsv'
      )
      printf '%s %s %s %s %s %s\n' "$fl" "$pin" "$x" "$y" "$w" "$h" > "$f"
      b=""
      [ "$fl"  != true ] && b+=$(toggle_float "$addr")
      ${lib.optionalString cfg.pinned ''[ "$pin" != true ] && b+=$(toggle_pin "$addr")''}
      b+=$(resize_to "$addr" ${toString cfg.size.width} ${toString cfg.size.height})
      b+=$(move_to "$addr" "${scriptX}" "${scriptY}")
      hyprctl --batch "''${b% ; }"
    fi
  '';

  # Hides every PiP and pinned floating window; a second press restores them.
  # Pinned windows can't change workspace, so the stash unpins and is tracked by workspace, not pin.
  pip-hide = pkgs.writeShellScriptBin "hypr-pip-hide" ''
    set -eu
    PATH="${pkgs.hyprland}/bin:${pkgs.jq}/bin:$PATH"
    ${windowDispatch}

    hidden="special:pip-hidden"

    mapfile -t rows < <(
      hyprctl clients -j \
        | jq -r --arg re ${lib.escapeShellArg cfg.titleRegex} --arg hidden "$hidden" \
            '.[]
             | select((.workspace.name == $hidden)
                      or (.floating and (.pinned or (.title | test($re)))))
             | [.address, .workspace.name, .pinned] | @tsv'
    )
    [ "''${#rows[@]}" -eq 0 ] && exit 0

    # Hide unless every PiP is already hidden (then restore).
    mode=show
    for r in "''${rows[@]}"; do
      [ "$(printf '%s' "$r" | cut -f2)" != "$hidden" ] && mode=hide
    done

    cur=$(hyprctl activeworkspace -j | jq -r '.id')
    b=""
    for r in "''${rows[@]}"; do
      IFS=$'\t' read -r addr ws pin <<<"$r"
      if [ "$mode" = hide ]; then
        [ "$ws" = "$hidden" ] && continue
        [ "$pin" = true ] && b+=$(toggle_pin "$addr")
        b+=$(move_to_workspace "$addr" "$hidden")
      else
        [ "$ws" != "$hidden" ] && continue
        b+=$(move_to_workspace "$addr" "$cur")
        ${lib.optionalString cfg.pinned ''[ "$pin" != true ] && b+=$(toggle_pin "$addr")''}
      fi
    done
    b="''${b% ; }"
    [ -n "$b" ] && hyprctl --batch "$b"
  '';
in {
  options.modules.hyprland.pip = {
    size = {
      width = lib.mkOption {
        type = lib.types.int;
        default = 960;
        description = "PiP window width in pixels.";
      };
      height = lib.mkOption {
        type = lib.types.int;
        default = 540;
        description = "PiP window height in pixels.";
      };
    };

    corner = lib.mkOption {
      type = lib.types.enum ["top-right" "top-left" "bottom-right" "bottom-left"];
      default = "top-right";
      description = "Screen corner where PiP windows are placed.";
    };

    margin = lib.mkOption {
      type = lib.types.int;
      default = 20;
      description = "Distance from monitor edge in pixels.";
    };

    respectSourceSize = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        For browser PiP windows, skip the size-enforcement window rule so the
        browser keeps the video's native aspect ratio (no letterboxing). The
        manual `toggleKey` toggle still uses `size.{width,height}` since it
        applies to arbitrary windows, not video.
      '';
    };

    opacity = {
      focused = lib.mkOption {
        type = lib.types.float;
        default = 1.0;
        description = "Opacity when focused (0.0–1.0).";
      };
      unfocused = lib.mkOption {
        type = lib.types.float;
        default = 1.0;
        description = ''
          Opacity when unfocused (0.0–1.0). Defaults to 1.0 because video
          content looks wrong with transparency; lower it only for chrome-style
          PiP.
        '';
      };
      override = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Append the `override` keyword to opacity rules so they win over the
          global `inactive_opacity` setting. Required for fully-opaque PiP
          when the global setting is <1.0.
        '';
      };
    };

    pinned = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Pin PiP windows across all workspaces (macOS PiP behavior).";
    };

    rounding = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = null;
      description = "Per-window rounding for PiP (null = inherit global decoration.rounding).";
    };

    borderSize = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = null;
      description = "Per-window border size for PiP (null = inherit global general.border_size).";
    };

    activeBorderColor = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "rgba(ffffff60)";
      description = ''
        Override active border color for PiP. Format matches Hyprland color
        strings (e.g. `rgba(ffffff60)` or `rgb(ffffff)`).
      '';
    };

    inactiveBorderColor = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Override inactive border color for PiP. Only applied if
        `activeBorderColor` is also set (Hyprland's `border_color` rule expects
        both or one color).
      '';
    };

    titleRegex = lib.mkOption {
      type = lib.types.str;
      default = "^(Picture[- ]in[- ][Pp]icture)$";
      description = ''
        Regex matching browser PiP window titles. Default covers
        Firefox/Chromium spelling variants.
      '';
    };

    toggleKey = lib.mkOption {
      type = lib.types.str;
      default = "SUPER + p";
      example = "SUPER + SHIFT + p";
      description = ''
        Keys for the manual PiP toggle, as Hyprland's hl.bind takes them. It
        applies to whatever window is currently active.
      '';
    };

    hideKey = lib.mkOption {
      type = lib.types.str;
      default = "SUPER + ALT + p";
      example = "SUPER + backslash";
      description = ''
        Keys for temporarily hiding the browser PiP window, as Hyprland's
        hl.bind takes them. Press once to stash it out of sight, again to bring
        it back. Applies to windows matching `titleRegex`, not the active
        window.
      '';
    };
  };

  # Title rules catch browser PiP; the toggle bind applies the same treatment to any window via pip-toggle.
  config.wayland.windowManager.hyprland.settings = {
    window_rule = [
      ({
          match.title = cfg.titleRegex;
          float = true;
          move = moveExpr;
          inherit opacity;
          # Browsers recreate the PiP surface on video transitions, which can steal focus and drop a game's fullscreen.
          no_initial_focus = true;
          suppress_event = "activate activatefocus fullscreen maximize fullscreenoutput";
        }
        // lib.optionalAttrs (!cfg.respectSourceSize) {size = [cfg.size.width cfg.size.height];}
        // lib.optionalAttrs cfg.pinned {pin = true;}
        // lib.optionalAttrs (cfg.rounding != null) {inherit (cfg) rounding;}
        // lib.optionalAttrs (cfg.borderSize != null) {border_size = cfg.borderSize;}
        // lib.optionalAttrs (cfg.activeBorderColor != null) {
          border_color = cfg.activeBorderColor + lib.optionalString (cfg.inactiveBorderColor != null) " ${cfg.inactiveBorderColor}";
        })
    ];

    bind = [
      (hypr.bind cfg.toggleKey (hypr.exec "${pip-toggle}/bin/hypr-pip-toggle"))
      (hypr.bind cfg.hideKey (hypr.exec "${pip-hide}/bin/hypr-pip-hide"))
    ];
  };
}
