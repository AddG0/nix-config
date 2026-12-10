# GPU Screen Recorder replay buffer.
#
# Importing hosts must set `services.gpu-screen-recorder.display`, and usually
# `matchMonitorName`. HDR monitors record direct (KMS) with an HDR codec; the
# module converts those clips to SDR (see its `hdrClips`).
{
  lib,
  pkgs,
  ...
}: let
  # GSR matches pipewire node.name exactly; VLC's embeds its version, minus nixpkgs' -N suffix.
  vlcAudioName = "VLC media player (LibVLC ${lib.head (lib.splitString "-" pkgs.vlc.version)})";

  # Sorts each saved clip into <Steam game name>/, or Minecraft/<instance>/, and
  # prints its final path for the module's post-save steps.
  clipSavedScript = pkgs.writeShellApplication {
    name = "gsr-clip-saved";
    runtimeInputs = with pkgs; [coreutils gnugrep gnused];
    text = ''
      file="''${1:?usage: gsr-clip-saved <filepath> [type]}"
      [ -f "$file" ] || exit 0

      # -z splits on NUL so values keep any spaces.
      proc_env() {
        grep -aohz "$1" /proc/[0-9]*/environ 2>/dev/null \
          | tr '\0' '\n' | cut -d= -f2- | head -1 || true
      }

      # A slash in a game or instance name would fork the path.
      sanitize() {
        printf '%s' "$1" | tr '/' '_'
      }

      # SteamAppId is in the env of every process Steam launches a game in (0 for
      # non-Steam shortcuts) — covers Proton, and ignores which window is focused.
      appid=$(proc_env 'SteamAppId=[1-9][0-9]*')
      # PrismLauncher's INST_NAME is the display name, not the dir id.
      inst=$(proc_env 'INST_NAME=.*')

      if [ -n "$appid" ]; then
        name=$(sed -n 's|^[[:space:]]*"name"[[:space:]]*"\(.*\)"|\1|p' \
          "$HOME/.steam/root/steamapps/appmanifest_$appid.acf" 2>/dev/null | head -1 || true)
        subdir=$(sanitize "''${name:-AppID $appid}")
      elif [ -n "$inst" ]; then
        # Instances are profiles rather than separate games, so keep them together.
        subdir="Minecraft/$(sanitize "$inst")"
      else
        echo "gsr-clip-saved: no game running, leaving clip in place" >&2
        echo "$file"
        exit 0
      fi

      dir="$(dirname "$file")/$subdir"
      mkdir -p "$dir"
      mv -- "$file" "$dir/"
      echo "gsr-clip-saved: $subdir <- $(basename "$file")" >&2
      echo "$dir/$(basename "$file")"
    '';
  };

  replayUnit = "gpu-screen-recorder-replay.service";
in {
  services.gpu-screen-recorder = {
    enable = true;
    postRecordSeconds = 10;
    postSaveScript = clipSavedScript;
    # Each entry is a track; players default to the first, so music stays opt-in.
    audioDevices = [
      "app-inverse:spotify|app-inverse:Zen|app-inverse:${vlcAudioName}|default_input"
      "app:spotify|app:Zen|app:${vlcAudioName}"
    ];
  };

  wayland.windowManager.hyprland.settings.bind = ["SUPER,x,exec,save-gsr-replay"];
  programs.niri.settings.binds = {
    "Mod+X".action.spawn = "save-gsr-replay";
    "Mod+F10".action.spawn = ["systemctl" "--user" "stop" replayUnit];
    "Mod+F11".action.spawn = ["systemctl" "--user" "start" replayUnit];
  };

  programs.plasma.hotkeys.commands = {
    "save-replay" = {
      name = "Save Replay (Last 60s)";
      key = "Meta+X";
      command = "save-gsr-replay";
    };
    "stop-replay-buffer" = {
      name = "Stop GPU Screen Recorder Replay Buffer";
      key = "Meta+F10";
      command = "systemctl --user stop ${replayUnit}";
    };
    "start-replay-buffer" = {
      name = "Start GPU Screen Recorder Replay Buffer";
      key = "Meta+F11";
      command = "systemctl --user start ${replayUnit}";
    };
  };
}
