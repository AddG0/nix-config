# shellcheck shell=bash
# Lowers each new floating window under a playing fullscreen video on its workspace, so popups wait behind it.
socket="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"

# Succeeds when any of the given PIDs owns an MPRIS player that is playing.
plays_media() {
  local bus names name reply playback
  if ! bus=$(busctl --user list --json=short); then
    echo "listing D-Bus names for PIDs $* failed" >&2
    return 1
  fi
  if ! names=$(jq -r '($ARGS.positional | map(tonumber)) as $pids
    | .[] | select((.name | startswith("org.mpris.MediaPlayer2.")) and (.pid | IN($pids[]))) | .name
  ' --args "$@" <<<"$bus"); then
    echo "reading D-Bus names for PIDs $* failed" >&2
    return 1
  fi

  for name in $names; do
    if ! reply=$(busctl --user --json=short get-property "$name" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player PlaybackStatus) ||
      ! playback=$(jq -r .data <<<"$reply"); then
      echo "reading playback status of $name failed" >&2
      continue
    fi
    [ "$playback" = Playing ] && return 0
  done
  return 1
}

# Hyprland maps every new floating window above a fullscreen one; sending it to the bottom clears that.
lower_if_over_video() {
  local window=$1 clients fullscreen_pids reply status=0
  if ! clients=$(hyprctl -j clients); then
    echo "listing clients for new window $window failed" >&2
    return
  fi

  # Pinned windows (PiP) stay above anyway. A keybind's fullscreen leaves fullscreenClient at 0.
  fullscreen_pids=$(jq -r --arg window "$window" '
    (map(select(.address == $window)) | first) as $new
    | if $new != null and $new.floating and $new.fullscreen == 0 and ($new.pinned | not)
      then .[] | select(.workspace.id == $new.workspace.id and .fullscreen != 0 and .fullscreenClient != 0) | .pid
      else empty end
  ' <<<"$clients") || status=$?
  if [ "$status" -ne 0 ]; then
    echo "reading clients for new window $window failed (jq exit $status)" >&2
    return
  fi

  # shellcheck disable=SC2086 # one PID per word
  [ -n "$fullscreen_pids" ] && plays_media $fullscreen_pids || return 0

  reply=$(hyprctl dispatch "hl.dsp.window.alter_zorder({ mode = \"bottom\", window = \"address:$window\" })" 2>&1) || status=$?
  if [ "$status" -ne 0 ] || [ "$reply" != ok ]; then
    echo "lowering window $window under fullscreen failed (hyprctl exit $status): $reply" >&2
  fi
}

# openwindow>>ADDRESS,WORKSPACE,CLASS,TITLE
while IFS= read -r event; do
  case "$event" in
  # Safe Eyes breaks must cover the video; its own listener fullscreens them.
  "openwindow>>"*",io.github.slgobinath.SafeEyes,"*) ;;
  "openwindow>>"*)
    window="${event#openwindow>>}"
    lower_if_over_video "0x${window%%,*}"
    ;;
  esac
done < <(socat -u UNIX-CONNECT:"$socket" -)

echo "Hyprland event socket $socket closed" >&2
exit 1
