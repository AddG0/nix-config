# The screenshot command: a direct slurp + grim pipeline, one capture at a time. Every shot includes the cursor.
{
  pkgs,
  colors,
}:
pkgs.writeShellApplication {
  name = "screenshot";
  runtimeInputs = with pkgs; [hyprland hyprpicker slurp grim wl-clipboard libnotify jq coreutils systemd util-linux];
  text = ''
    # Hyprland's exec drops stderr, so errexit would kill the script silently.
    exec 2> >(systemd-cat -t screenshot -p warning)
    set -E
    trap 'notify-send "Screenshot failed" "line $LINENO: $BASH_COMMAND (journalctl --user -t screenshot)" -t 10000 -a screenshot' ERR

    mode="region"
    while [ $# -gt 0 ]; do
      case "$1" in
        -m|--mode) mode="$2"; shift 2 ;;
        *) shift ;;
      esac
    done

    # A second press while a shot is open would stack overlays and save the swapped look as the original.
    exec 9>"''${XDG_RUNTIME_DIR:-/tmp}/screenshot.lock"
    if ! flock -n 9; then exit 0; fi

    # The monitor under the cursor, not the focused one.
    mon=$(hyprctl --batch -j "cursorpos ; monitors" | jq -s -f ${./monitor-under-cursor.jq})
    name=$(jq -r '.name' <<<"$mon")

    case "$mode" in
      region) ;;
      output)
        # By output name, not geometry: a hand-built geometry mixes logical
        # position with physical size and breaks on scaled monitors.
        grim_target=(-c -o "$name")
        ;;
      window)
        geometry=$(hyprctl activewindow -j | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
        grim_target=(-c -g "$geometry")
        ;;
      *)
        echo "usage: screenshot -m {region|output|window}" >&2
        exit 1
        ;;
    esac

    # hyprctl exits non-zero only on some rejections, so go by the reply.
    hypr_eval() {
      local reply
      reply=$(hyprctl eval "$1" 2>&1) || true
      if [ "$reply" != ok ]; then
        echo "Hyprland rejected the screenshot look: $reply" >&2
        return 1
      fi
    }

    # Set the EXIT trap before mutating anything, so state is restored even
    # on grim failure or Ctrl-C.
    freeze_pid=""
    restore() {
      if [ -n "$freeze_pid" ]; then kill "$freeze_pid" 2>/dev/null || true; fi
      hypr_eval 'if look_before_shot then hl.config(look_before_shot); look_before_shot = nil end'
    }
    trap restore EXIT

    # Draw the focused window as unfocused, so its highlight stays out of the shot
    # without touching focus; animations off so the border doesn't fade mid-capture.
    # A reload clears the saved look, and has restored it already.
    hypr_eval '
      local function look(border, shadow, animate)
        return {
          general = { ["col.active_border"] = border },
          decoration = { shadow = { color = shadow } },
          animations = { enabled = animate },
        }
      end
      local get = hl.get_config
      look_before_shot = look(get("general.col.active_border"), get("decoration.shadow.color"), get("animations.enabled"))
      hl.config(look(get("general.col.inactive_border"), get("decoration.shadow.color_inactive"), false))
    '
    sleep 0.05

    outdir="$HOME/Pictures/Screenshots"
    mkdir -p "$outdir"
    outfile="$outdir/$(date +%Y-%m-%d_%H-%M-%S).png"

    if [ "$mode" = region ]; then
      # Freeze first so the overlay shows at once; grim later reads the frozen frame, hover states and cursor included.
      monitors=$(hyprctl monitors -j | jq length)
      hyprpicker -r -z -c >/dev/null 2>&1 9>&- &
      freeze_pid=$!
      # slurp must map after the freeze, or the freeze stacks over its selection box.
      frozen=""
      for _ in $(seq 100); do
        if hyprctl layers -j | jq -e --argjson n "$monitors" '[.. | objects | select(.namespace? == "hyprpicker")] | length >= $n' >/dev/null; then
          frozen=1
          break
        fi
        sleep 0.01
      done
      # Unfrozen, grim would read the live screen instead of the moment of the keypress.
      if [ -z "$frozen" ]; then
        notify-send "Screenshot failed" "The screen freeze (hyprpicker) never appeared on all $monitors monitors" -t 10000 -a screenshot
        exit 1
      fi
      # Dim everything but the selection, which stays clear so it reads as a window into the frozen frame.
      if ! geometry=$(slurp -b "#${colors.base00}99" -c "#${colors.base0D}ff" -s "#00000000" -w 2); then exit 0; fi
      # Native for the monitor under the cursor; selections elsewhere get resampled.
      # No grim -c: the cursor is already in the freeze, and the live one sits on the selection's corner.
      grim_target=(-s "$(jq -r '.scale' <<<"$mon")" -g "$geometry")
    fi
    # zlib level 1: the default levels take ~2 s to encode a 4K PNG.
    grim -l 1 "''${grim_target[@]}" "$outfile"
    # wl-copy forks a daemon that serves the clipboard; it must not inherit the lock.
    wl-copy --type image/png < "$outfile" 9>&-
    notify-send "Screenshot saved" "$outfile" -i "$outfile" -t 5000 -a screenshot
  '';
}
