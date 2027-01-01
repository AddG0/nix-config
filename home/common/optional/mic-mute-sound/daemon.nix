# mic-mute-sound-daemon: plays a cue when the default mic goes between muted and unmuted, and nothing when a mic appears or the default changes.
{
  writeShellApplication,
  gnused,
  pipewire,
  pulseaudio,
  wireplumber,
  muteSound,
  unmuteSound,
}:
writeShellApplication {
  name = "mic-mute-sound-daemon";
  runtimeInputs = [gnused pipewire pulseaudio wireplumber];
  text = ''
    # Sets mic and state, both empty while there is no default mic, as at login.
    read_default_mic() {
      local volume
      state=""
      mic=$(wpctl inspect @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | sed -n '1s/^id \([0-9]*\),.*/\1/p') || mic=""
      if [ -z "$mic" ]; then return 0; fi
      volume=$(wpctl get-volume "$mic" 2>/dev/null) || return 0
      case "$volume" in
        *MUTED*) state=muted ;;
        *) state=unmuted ;;
      esac
    }

    play() {
      pw-play --volume=0.2 "$1" >/dev/null &
    }

    read_default_mic
    pactl subscribe | {
      while IFS= read -r event; do
        case "$event" in
          *"on source"* | *"on server"*) ;;
          *) continue ;;
        esac
        last_mic=$mic
        last_state=$state
        read_default_mic
        if [ "$mic" != "$last_mic" ]; then continue; fi
        case "$last_state>$state" in
          "unmuted>muted") play "${muteSound}" ;;
          "muted>unmuted") play "${unmuteSound}" ;;
        esac
      done
      # systemd kills a cue still playing once the daemon exits.
      wait
    }
  '';
}
