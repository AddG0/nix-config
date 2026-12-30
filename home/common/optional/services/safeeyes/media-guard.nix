# Pauses Safe Eyes while a browser plays media.
{
  lib,
  pkgs,
  ...
}:
(import ./mk-guard.nix {inherit lib pkgs;}).mkGuard {
  name = "media";
  description = "Disable Safe Eyes while a browser is playing media (heuristic: video)";
  runtimeInputs = with pkgs; [glib dbus];

  # Browser MPRIS players only, so music apps don't count; browser audio still triggers.
  conditionFn = ''
    list_mpris_names() {
      # Pull org.mpris.MediaPlayer2.* names out of the bus's ListNames result.
      gdbus call --session --dest org.freedesktop.DBus \
        --object-path /org/freedesktop/DBus \
        --method org.freedesktop.DBus.ListNames 2>/dev/null \
        | grep -oE 'org\.mpris\.MediaPlayer2\.[A-Za-z0-9._-]+'
    }

    condition_active() {
      local name name_tail player_base state
      while IFS= read -r name; do
        name_tail="''${name#org.mpris.MediaPlayer2.}"
        # First label after the namespace identifies the player; Firefox uses
        # "firefox.instance_N", chromium-based uses "chromium.instance_N", etc.
        player_base="''${name_tail%%.*}"
        case "$player_base" in
          firefox|chromium|chrome|brave|vivaldi|librewolf|waterfox) ;;
          *) continue ;;
        esac
        state=$(gdbus call --session --dest "$name" \
          --object-path /org/mpris/MediaPlayer2 \
          --method org.freedesktop.DBus.Properties.Get \
          org.mpris.MediaPlayer2.Player PlaybackStatus 2>/dev/null) || continue
        [[ "$state" == *Playing* ]] && return 0
      done < <(list_mpris_names)
      return 1
    }
  '';

  # Coalesced: PropertiesChanged trickles constantly during playback.
  eventLoop = ''
    reconcile

    coalesce_reconcile 1 5 < <(dbus-monitor --session \
      "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',arg0='org.mpris.MediaPlayer2.Player'" \
      "type='signal',interface='org.freedesktop.DBus',member='NameOwnerChanged',arg0namespace='org.mpris.MediaPlayer2'" \
      2>/dev/null | grep --line-buffered -E 'PropertiesChanged|NameOwnerChanged' || true)
  '';
}
