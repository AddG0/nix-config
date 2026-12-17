# Points each Proton prefix's Beat Saber save folder at one shared folder, folding in whatever a prefix saved on its own.
{
  writeShellApplication,
  coreutils,
  jq,
}:
writeShellApplication {
  name = "beat-saber-share-saves";
  runtimeInputs = [coreutils jq];
  text = ''
    if [ "$#" -lt 2 ]; then
      echo "usage: beat-saber-share-saves <shared save folder> <proton prefix>... (earlier prefixes win settings)" >&2
      exit 2
    fi
    shared=$1
    shift
    merged_prefix_saves="$(dirname "$shared")/merged-prefix-saves"
    save_path="drive_c/users/steamuser/AppData/LocalLow/Hyperbolic Magnetism/Beat Saber"

    # Fills in files the shared folder lacks and folds level stats and totals into its PlayerData.dat.
    # The merged PlayerData.dat lands last, so a failure before it leaves nothing counted twice on a retry.
    fold_in() {
      local from=$1 merged="" had_player_data=false
      mkdir -p "$shared" || return 1
      [ -f "$shared/PlayerData.dat" ] && had_player_data=true
      if $had_player_data && [ -f "$from/PlayerData.dat" ]; then
        merged=$(mktemp "$shared/PlayerData.dat.merge.XXXXXX") || return 1
        if ! jq -c -n --slurpfile base "$shared/PlayerData.dat" --slurpfile other "$from/PlayerData.dat" \
          -f ${./merge-player-data.jq} >"$merged"; then
          rm -f "$merged"
          echo "beat-saber-share-saves: could not merge $from/PlayerData.dat into $shared/PlayerData.dat" >&2
          return 1
        fi
      fi
      if ! cp -r --update=none "$from/." "$shared/"; then
        rm -f "$merged"
        # Otherwise a retry would merge this prefix's PlayerData.dat with its own copy.
        $had_player_data || rm -f "$shared/PlayerData.dat"
        echo "beat-saber-share-saves: could not copy $from into $shared" >&2
        return 1
      fi
      if [ -n "$merged" ]; then
        mv "$merged" "$shared/PlayerData.dat" || return 1
      fi
    }

    for prefix in "$@"; do
      # A prefix Proton has not built yet: creating folders in it would interfere with its setup.
      [ -d "$prefix/drive_c/users/steamuser" ] || continue
      saves="$prefix/$save_path"

      if [ -L "$saves" ]; then
        target=$(readlink "$saves")
        if [ "$target" = "$shared" ]; then
          # A link to a missing folder would make every save fail inside the game.
          mkdir -p "$shared"
          continue
        fi
        rm "$saves"
        if [ -d "$target" ] && ! fold_in "$target"; then
          ln -s "$target" "$saves"
          exit 1
        fi
      elif [ -d "$saves" ]; then
        # Detached first, so a retry after a failure never finds this folder still in the prefix.
        mkdir -p "$merged_prefix_saves"
        kept=$(mktemp -d "$merged_prefix_saves/$(date +%Y%m%d-%H%M%S)-XXXXXX")
        mv "$saves" "$kept/Beat Saber"
        if ! fold_in "$kept/Beat Saber"; then
          mv "$kept/Beat Saber" "$saves"
          rmdir "$kept"
          exit 1
        fi
      fi

      mkdir -p "$shared" "$(dirname "$saves")"
      # A link on the folder, not PlayerData.dat: the game File.Replaces that file on every save.
      ln -s "$shared" "$saves"
    done
  '';
}
