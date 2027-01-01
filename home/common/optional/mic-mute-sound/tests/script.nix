# The mute cue daemon against a fake mic whose states ./daemon.bats lists.
{
  harness,
  lib,
  pkgs,
  ...
}: let
  # Each inspect moves to the next line of $FIXTURE/states: `<id> <wpctl volume line>`, or `none` for no default mic.
  wpctl = pkgs.writeShellScriptBin "wpctl" ''
    if [ "$1" = inspect ]; then
      head -n 1 "$FIXTURE/states" > "$FIXTURE/now"
      sed -i 1d "$FIXTURE/states"
    fi
    read -r id volume < "$FIXTURE/now"
    if [ "$id" = none ]; then
      echo "Translate ID error" >&2
      exit 3
    fi
    case "$1" in
      inspect) echo "id $id, type PipeWire:Interface:Node" ;;
      get-volume) echo "$volume" ;;
    esac
  '';
  pactl = pkgs.writeShellScriptBin "pactl" ''cat "$FIXTURE/events"'';
  pw-play = pkgs.writeShellScriptBin "pw-play" ''echo "''${!#}" >> "$FIXTURE/played"'';

  daemon = pkgs.callPackage ../daemon.nix {
    wireplumber = wpctl;
    pulseaudio = pactl;
    pipewire = pw-play;
    muteSound = "mute-cue";
    unmuteSound = "unmute-cue";
  };
in
  harness.bats "mic-mute-sound" [./daemon.bats] {
    micMuteSound = lib.getExe daemon;
  }
