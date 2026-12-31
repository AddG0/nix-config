# shellcheck shell=bash
# Hyprland backend: events are socket2 lines, windows hyprctl clients, actions one hyprctl --batch.

# opened_id <event>: the window's address, for an openwindow event.
opened_id() {
  case $1 in
  openwindow'>>'*)
    local address=${1#openwindow>>}
    echo "0x${address%%,*}"
    ;;
  esac
}

# closed_id <event>: the window's address, for a closewindow event; Hyprland reuses addresses.
closed_id() {
  case $1 in
  closewindow'>>'*) echo "0x${1#closewindow>>}" ;;
  esac
}

# window_state <address>: {class, title, floating, width, output, output_width, outputs, fullscreen, hidden}, or nothing once it has closed; hidden means on a special workspace.
window_state() {
  jq -c --arg a "$1" --argjson monitors "$(hyprctl -j monitors)" '
    .[] | select(.address == $a) | .monitor as $m | ($monitors[] | select(.id == $m)) as $mon
    | {class, title, floating, width: .size[0], output: $mon.name, output_width: ($mon.width / $mon.scale),
       outputs: [$monitors[].name], fullscreen: (.fullscreen == 2), hidden: (.workspace.name // "" | startswith("special"))}' <<<"$(hyprctl -j clients)"
}

# fullscreen_on <address> <output or empty>: moves the window to the output's shown workspace if it is elsewhere, tiles it, then fullscreens it.
fullscreen_on() {
  local monitors workspace reply
  local -a commands=()
  if [ -n "$2" ]; then
    monitors=$(hyprctl -j monitors)
    if [ "$(jq -r --arg a "$1" '.[] | select(.address == $a) | .monitor' <<<"$(hyprctl -j clients)")" != "$(jq -r --arg o "$2" '.[] | select(.name == $o) | .id' <<<"$monitors")" ]; then
      workspace=$(jq -r --arg o "$2" '.[] | select(.name == $o) | .activeWorkspace.id' <<<"$monitors")
      commands+=("dispatch hl.dsp.window.move({ workspace = \"$workspace\", follow = false, window = \"address:$1\" })")
    fi
  fi
  commands+=(
    "dispatch hl.dsp.window.float({ action = \"disable\", window = \"address:$1\" })"
    "dispatch hl.dsp.focus({ window = \"address:$1\" })"
    'dispatch hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set" })'
  )
  reply=$(IFS=';' && hyprctl --batch "${commands[*]}" 2>&1) || true
  # hyprctl exits 0 when Hyprland rejects a command, so the reply is the only signal.
  if tr -s ' ' '\n' <<<"$reply" | grep -qvx -e ok -e ''; then
    echo "game-fullscreen: Hyprland rejected fullscreening $1: $reply" >&2
    return 1
  fi
}
