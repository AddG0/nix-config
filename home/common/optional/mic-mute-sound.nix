# Discord-style mute/unmute cue whenever the default mic is muted, by any app or key; a pactl daemon since WirePlumber 0.5 scripts can't run programs.
{
  pkgs,
  lib,
  ...
}: let
  muteSound = pkgs.fetchurl {
    url = "https://www.myinstants.com/media/sounds/discordmute_IZNcLx2.mp3";
    sha256 = "4c73fcd425d8dddfef0d2ad970f2fd414be7eb1d190f49b7098e8d638f438039";
  };
  unmuteSound = pkgs.fetchurl {
    url = "https://www.myinstants.com/media/sounds/discord-unmute-sound.mp3";
    sha256 = "b7f6ec23ccabb8183ee2e8073fd4213cffa2241a312bdb1105ee9f0b2cca5576";
  };

  daemon = pkgs.writeShellScript "mic-mute-sound-daemon" ''
    set -u
    export PATH=${lib.makeBinPath [pkgs.wireplumber pkgs.pulseaudio pkgs.pipewire pkgs.gnugrep]}:$PATH

    current_state() {
      wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null \
        | grep -q MUTED && echo muted || echo unmuted
    }

    play() {
      # Fire-and-forget so we don't block the event loop on a ~1s cue.
      pw-play --volume=0.2 "$1" >/dev/null 2>&1 &
    }

    # Capture initial state without playing — avoids a chirp on service start.
    prev=$(current_state)

    # `pactl subscribe` emits e.g. "Event 'change' on source #50". We don't
    # care which numeric event fired; we just re-check the default source's
    # state on anything that could have touched it.
    pactl subscribe | while IFS= read -r line; do
      case "$line" in
        *"on source"*|*"on server"*)
          cur=$(current_state)
          if [ "$cur" != "$prev" ]; then
            case "$cur" in
              muted)   play "${muteSound}" ;;
              unmuted) play "${unmuteSound}" ;;
            esac
            prev="$cur"
          fi
          ;;
      esac
    done
  '';
in {
  systemd.user.services.mic-mute-sound = {
    Unit = {
      Description = "Play a sound on default-mic mute/unmute transitions";
      After = ["pipewire.service" "wireplumber.service"];
      Wants = ["pipewire.service" "wireplumber.service"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      Type = "simple";
      ExecStart = "${daemon}";
      # `pactl subscribe` exits 0 when pipewire-pulse restarts under it.
      Restart = "always";
      RestartSec = 5; # under systemd's 5-starts-in-10s limit if pipewire is down
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
