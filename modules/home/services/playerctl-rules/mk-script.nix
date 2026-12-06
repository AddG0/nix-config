# Builds the watcher script for a single player. Pure (no module/config
# dependency) so tests/playerctl-rules.bats can run it directly with a stub
# playerctl. `package` and `audioTools` (pactl + jq) only seed the script's PATH.
{
  lib,
  writeShellApplication,
  package,
  audioTools,
  player,
  pcfg,
  debug ? false,
}: let
  pc = "playerctl --player=${player}";

  isMute = pcfg.action == "mute";
  isSkip = pcfg.command == null && lib.elem pcfg.action ["next" "previous"];
  # Mute and skip rules silence a matching track first; a skip that works only shortens the silence.
  holdsMute = isMute || isSkip;
  announces = isSkip && pcfg.announcedTrack != null;

  # Append the trackid to the watched format: playerctl --follow suppresses
  # repeats of identical output, so two back-to-back tracks with the same
  # artist/title (e.g. Spotify's "DJ X - Up next" segments) would collapse into
  # one event. The trackid keeps them distinct; it is stripped before matching.
  followFmt = "${pcfg.format}\t{{mpris:trackid}}";
  progressFmt = "{{mpris:trackid}}\t{{position}}\t{{mpris:length}}";
  # Status makes a resume an event: pausing changes no metadata, and Spotify drops its stream while paused.
  eventFmt = "{{status}}\t${followFmt}";

  # A stderr line (visible in the service journal), compiled out unless debug.
  dbg = msg: lib.optionalString debug ''echo "playerctl-rule-dbg[$PLAYER]: ${msg}" >&2'';

  # Connect mirrors the active device's track into every client's MPRIS; act only where audio plays.
  # Polled up to 12s: after quick skips a DJ segment stays corked while loading (seen for 1.6s).
  localGate = ''
    playing_here() {
      local i r
      for ((i = 1; i <= 120; i++)); do
        pactl -f json list sink-inputs 2>/dev/null | jq -e --arg p "$PLAYER" \
          'any(.[]; .corked == false and (.properties["application.name"] // "" | ascii_downcase) == $p)' >/dev/null \
          && return 0
        if ((i % 5 == 0)); then
          r=$(${pc} metadata --format ${lib.escapeShellArg followFmt} 2>/dev/null || true)
          if [[ -n "$r" && "''${r#*$'\t'}" != "$1" ]]; then return 1; fi
        fi
        sleep 0.1
      done
      return 1
    }
  '';

  muteCmd =
    if isMute && pcfg.command != null
    then pcfg.command
    else "set_stream_mute 1";
  unmuteCmd =
    if isMute && pcfg.unmuteCommand != null
    then pcfg.unmuteCommand
    else "set_stream_mute 0";

  muteHelpers = ''
    # $1 = the mute state wanted; prints the player's streams not already in it.
    stream_ids() {
      # 2>/dev/null: pactl's "Invalid non-ASCII" stderr is about other apps' stream titles.
      pactl -f json list sink-inputs 2>/dev/null | jq -r --arg p "$PLAYER" --argjson m "$1" \
        '.[] | select((.properties["application.name"] // "" | ascii_downcase) == $p and (.mute // false) != $m) | .index'
    }
    set_stream_mute() {
      local i want=false
      if [ "$1" = 1 ]; then want=true; fi
      for i in $(stream_ids "$want"); do
        pactl set-sink-input-mute "$i" "$1" || log "could not set mute=$1 on audio stream $i"
      done
    }
    muted=false
    # Re-applied on every call: a stream recreated after a pause starts unmuted.
    hold_mute() {
      if [ "$muted" = false ]; then
        log "muting while \"$1\" plays"
        muted=true
      fi
      ${muteCmd}
    }
    release_mute() {
      if [ "$muted" = true ]; then
        log "unmuting"
        ${unmuteCmd}
        muted=false
      fi
    }
    trap release_mute EXIT
    trap 'exit 143' INT TERM
  '';

  skipHelpers =
    ''
      declare -A skipped=()
      # Sets $now to the track after a skip off trackid $1, waiting up to 8s: Spotify took 3.5-4.9s at a natural DJ break.
      settle() {
        local i r
        now=""
        for ((i = 1; i <= 80; i++)); do
          sleep 0.1
          r=$(${pc} metadata --format ${lib.escapeShellArg followFmt} 2>/dev/null || true)
          if [ -n "$r" ]; then now=$r; fi
          if [[ "$now" == *$'\t'?* && "''${now#*$'\t'}" != "$1" ]]; then return; fi
        done
      }
      # $1 is a track's "<title>\t<trackid>".
      skip() {
        log "skipping \"''${1%%$'\t'*}\""
        ${pc} ${pcfg.action} || true
      }
    ''
    + lib.optionalString announces ''
      # Prints the trackid that track $1 announces: `from` swapped for `to`.
      # An all-zero id is a placeholder (Spotify's DJ X Welcome) and announces nothing.
      announced_track() {
        local from=${lib.escapeShellArg pcfg.announcedTrack.from} to=${lib.escapeShellArg pcfg.announcedTrack.to}
        if [[ "$1" != *"$from"* || "''${1##*/}" =~ ^0+$ ]]; then return 0; fi
        echo "''${1/"$from"/"$to"}"
      }
      song_ends="" last_song="" paused_at=""
      # $1 = a non-matching "<metadata>\t<trackid>" now playing; sets $last_song, and $song_ends (µs) from its position.
      note_song() {
        local r pos len
        song_ends=""
        if [[ -z "$1" ]]; then return; fi
        last_song=''${1#*$'\t'}
        r=$(${pc} metadata --format ${lib.escapeShellArg progressFmt} 2>/dev/null || true)
        # A buffered event: the player has moved on, and that track's own event will set it.
        if [[ "''${r%%$'\t'*}" != "''${1#*$'\t'}" ]]; then return; fi
        r=''${r#*$'\t'}
        pos=''${r%%$'\t'*} len=''${r#*$'\t'}
        if [[ "$pos" =~ ^[0-9]+$ && "$len" =~ ^[0-9]+$ ]]; then
          song_ends=$((''${EPOCHREALTIME//[!0-9]/} + len - pos))
        fi
      }
      # Time spent paused doesn't count towards the song ending.
      pause_song() {
        if [[ -n "$song_ends" && -z "$paused_at" ]]; then paused_at=''${EPOCHREALTIME//[!0-9]/}; fi
      }
      resume_song() {
        if [[ -n "$paused_at" ]]; then
          if [[ -n "$song_ends" ]]; then song_ends=$((song_ends + ''${EPOCHREALTIME//[!0-9]/} - paused_at)); fi
          paused_at=""
        fi
      }
      # The song before the segment stopped over 15s short of its end (crossfade margin): the user skipped onto it.
      skipped_onto() {
        [[ -n "$song_ends" ]] && ((''${EPOCHREALTIME//[!0-9]/} < song_ends - 15000000))
      }
      # A skip can carry past the track segment $1 announced; Previous steps back onto it.
      return_to_announced() {
        local target
        target=$(announced_track "$1")
        if [[ -z "$target" || "''${now#*$'\t'}" == "$target" ]]; then return; fi
        if [[ "$target" == "$last_song" ]]; then
          log "the segment announced the song that just played ($target); not returning to it"
          return
        fi
        log "returning to the announced track $target"
        ${pc} previous || true
        settle "''${now#*$'\t'}"
        if [[ "''${now#*$'\t'}" != "$target" ]]; then
          log "previous landed on \"''${now%%$'\t'*}\", not the announced track $target"
        fi
      }
    '';

  # $tid keys the segment; --follow replays the transitions we skip through as
  # fresh events, so ignore any we have already acted on.
  skipMatch = ''
    tid=''${raw#*$'\t'}
    if [ -n "''${skipped[$tid]:-}" ]; then
      ${dbg "already skipped [$tid]; ignoring buffered event"}
      if [ "$muted" = true ]; then hold_mute "$line"; fi
      continue
    fi
    hold_mute "$line"
    ${lib.optionalString announces ''
      returning=true
      if skipped_onto; then
        log "skipped onto \"$line\" by hand; not returning to the track it announces"
        returning=false
      fi
    ''}
    skipped[$tid]=1
    skip "$raw"
    # A second Next while MPRIS still shows the segment carries past the next song, so re-press only after settle's wait.
    for ((n = 1; n <= 4; n++)); do
      settle "$tid"
      if [ -z "$now" ]; then break; fi
      if ! matches "''${now%%$'\t'*}"; then
        ${dbg "landed on real audio after $n skip(s): now=[$now]"}
        ${lib.optionalString announces ''if [ "$returning" = true ]; then return_to_announced "$tid"; fi''}
        break
      fi
      if ((n == 4)); then break; fi
      if [[ "''${now#*$'\t'}" == "$tid" ]]; then log "the player ignored the skip; skipping again"; fi
      ${dbg "on a matching track [$now]; skipping it"}
      tid=''${now#*$'\t'}
      skipped[$tid]=1
      skip "$now"
    done
    if [ -n "$now" ] && matches "''${now%%$'\t'*}"; then
      log "still on \"''${now%%$'\t'*}\" after skipping; staying muted until it ends"
    else
      release_mute
    fi
  '';

  react =
    if holdsMute
    then ''
      if [ "$want" = true ]; then
        ${
        if isSkip
        then skipMatch
        else ''hold_mute "$line"''
      }
      else
        release_mute
        ${lib.optionalString announces ''if ! matches "$line"; then note_song "$raw"; fi''}
        ${lib.optionalString isSkip ''
        # Replays precede the real track, and Spotify reuses trackids (every Welcome is /media/000…).
        skipped=()
      ''}
      fi
    ''
    else ''
      if [ "$want" = true ] && [ "$acted" != "$raw" ]; then
        log "acting on \"$line\""
        if { ${
        if pcfg.command != null
        then pcfg.command
        else "${pc} ${pcfg.action}"
      }; }; then
          acted=$raw
        else
          log "action ${pcfg.action} failed on \"$line\" (exit $?); retrying on its next play"
        fi
      elif [ "$want" = false ]; then
        acted=""
      fi
    '';
in
  writeShellApplication {
    name = "playerctl-rule-${player}";
    runtimeInputs = [package] ++ audioTools;
    text = ''
      shopt -s nocasematch
      patterns=(${lib.concatMapStringsSep " " lib.escapeShellArg pcfg.patterns})
      export PLAYER=${player}
      log() { echo "playerctl-rule[$PLAYER]: $*"; }
      matches() {
        local s=$1 pat
        for pat in "''${patterns[@]}"; do
          [[ -n "$s" && "$s" == *"$pat"* ]] && return 0
        done
        return 1
      }
      ${localGate}${lib.optionalString holdsMute muteHelpers}${lib.optionalString isSkip skipHelpers}
      ${dbg "started; patterns=[\${patterns[*]}] action=${pcfg.action} format=[${eventFmt}]"}
      ${lib.optionalString (!holdsMute) ''acted=""''}
      # $raw = "<metadata>\t<trackid>"; $line = the matched metadata; $want = whether it matches here.
      while IFS= read -r ev; do
        status=''${ev%%$'\t'*}
        raw=''${ev#*$'\t'}
        line=''${raw%%$'\t'*}
        ${dbg "event: status=$status raw=[$raw]"}
        # Leave a paused track as it is (muted or not); its resume arrives as a Playing event. Empty = player gone.
        if [ -n "$ev" ] && [ "$status" != Playing ]; then
          ${lib.optionalString announces "pause_song"}
          continue
        fi
        ${lib.optionalString announces "resume_song"}
        want=false
        if matches "$line" && playing_here "''${raw#*$'\t'}"; then want=true; fi
        ${dbg "event: line=[$line] want=$want"}
        ${react}
      done < <(${pc} --follow --format ${lib.escapeShellArg eventFmt} metadata)
    '';
  }
