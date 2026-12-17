# beat-saber-share-saves against fixture Proton prefixes: who adopts, who merges, and that links hold.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert
  bats_load_library bats-file

  shared=$BATS_TEST_TMPDIR/data/beat-saber/save-data
  adopted=$BATS_TEST_TMPDIR/data/beat-saber/merged-prefix-saves
  bsm=$BATS_TEST_TMPDIR/bsmanager/pfx
  steam=$BATS_TEST_TMPDIR/steam/pfx
}

saves() { printf '%s' "$1/drive_c/users/steamuser/AppData/LocalLow/Hyperbolic Magnetism/Beat Saber"; }

built_prefix() { mkdir -p "$1/drive_c/users/steamuser"; }

# player_data <prefix> <favourite> <level stats as JSON objects>...
player_data() {
  local prefix=$1 favourite=$2
  shift 2
  mkdir -p "$(saves "$prefix")"
  jq -n --arg fav "$favourite" --argjson time "${#favourite}" '{
    version: "2.0.28",
    localPlayers: [{
      playerName: "player",
      favoritesLevelIds: [$fav],
      showedMissionHelpIds: [],
      missionsStatsData: [],
      levelsStatsData: $ARGS.positional | map(fromjson),
      playerAllOverallStatsData: {soloFreePlayOverallStatsData: {timePlayed: $time, playedLevelsCount: 1}}
    }],
    guestPlayers: []
  }' --args "$@" >"$(saves "$prefix")/PlayerData.dat"
}

stats() {
  printf '{"levelId":"%s","difficulty":%s,"beatmapCharacteristicName":"Standard","highScore":%s,"maxCombo":%s,"maxRank":%s,"fullCombo":%s,"validScore":true,"playCount":%s}' "$@"
}

level() { jq -c --arg id "$1" '.localPlayers[0].levelsStatsData[] | select(.levelId == $id) | {highScore, maxCombo, maxRank, fullCombo, playCount}' "$shared/PlayerData.dat"; }

share() { run "$shareSaves" "$shared" "$bsm" "$steam"; }

@test "the first prefix's saves become the shared folder and both prefixes link to it" {
  built_prefix "$bsm"
  built_prefix "$steam"
  player_data "$bsm" bsm "$(stats Lustre 4 100 10 1 false 2)"
  echo bsm-graphics >"$(saves "$bsm")/settings.ini"

  share

  assert_success
  assert_equal "$(readlink "$(saves "$bsm")")" "$shared"
  assert_equal "$(readlink "$(saves "$steam")")" "$shared"
  assert_equal "$(cat "$shared/settings.ini")" bsm-graphics
  assert_equal "$(level Lustre)" '{"highScore":100,"maxCombo":10,"maxRank":1,"fullCombo":false,"playCount":2}'
}

@test "a second prefix's history merges in: best of each stat, play counts and totals added, favourites combined" {
  built_prefix "$bsm"
  built_prefix "$steam"
  player_data "$bsm" bsm "$(stats Lustre 4 100 50 1 false 2)" "$(stats Origins 4 300 30 4 false 1)"
  player_data "$steam" steam "$(stats Lustre 4 200 20 3 true 1)" "$(stats SpinEternally 3 900 400 5 false 1)"

  share

  assert_success
  assert_equal "$(level Lustre)" '{"highScore":200,"maxCombo":50,"maxRank":3,"fullCombo":true,"playCount":3}'
  assert_equal "$(level Origins)" '{"highScore":300,"maxCombo":30,"maxRank":4,"fullCombo":false,"playCount":1}'
  assert_equal "$(level SpinEternally)" '{"highScore":900,"maxCombo":400,"maxRank":5,"fullCombo":false,"playCount":1}'
  assert_equal "$(jq -c '.localPlayers[0].favoritesLevelIds' "$shared/PlayerData.dat")" '["bsm","steam"]'
  assert_equal "$(jq '.localPlayers[0].playerAllOverallStatsData.soloFreePlayOverallStatsData.timePlayed' "$shared/PlayerData.dat")" 8
}

@test "each prefix's own saves are kept under merged-prefix-saves" {
  built_prefix "$bsm"
  built_prefix "$steam"
  player_data "$bsm" bsm "$(stats Lustre 4 100 10 1 false 1)"
  player_data "$steam" steam "$(stats Origins 4 300 30 4 false 1)"

  share

  assert_success
  run bash -c 'find "$1" -name PlayerData.dat -exec jq -r ".localPlayers[0].favoritesLevelIds[0]" {} + | sort | paste -sd " "' _ "$adopted"
  assert_output "bsm steam"
}

@test "settings the shared folder already has win; ones it lacks come from the prefix" {
  built_prefix "$bsm"
  built_prefix "$steam"
  player_data "$bsm" bsm
  echo bsm-graphics >"$(saves "$bsm")/settings.ini"
  player_data "$steam" steam
  echo steam-graphics >"$(saves "$steam")/settings.ini"
  echo steam-controllers >"$(saves "$steam")/ControllerProfiles.dat"

  share

  assert_success
  assert_equal "$(cat "$shared/settings.ini")" bsm-graphics
  assert_equal "$(cat "$shared/ControllerProfiles.dat")" steam-controllers
}

@test "a second launch changes nothing" {
  built_prefix "$bsm"
  built_prefix "$steam"
  player_data "$bsm" bsm "$(stats Lustre 4 100 10 1 false 2)"
  share
  local before
  before=$(cat "$shared/PlayerData.dat")

  share

  assert_success
  assert_equal "$(cat "$shared/PlayerData.dat")" "$before"
  assert_equal "$(level Lustre)" '{"highScore":100,"maxCombo":10,"maxRank":1,"fullCombo":false,"playCount":2}'
}

@test "a prefix Proton has not built yet is left alone" {
  built_prefix "$bsm"
  player_data "$bsm" bsm

  share

  assert_success
  assert_file_not_exists "$steam"
}

@test "a reset prefix that saved on its own again is merged back in and relinked" {
  built_prefix "$bsm"
  built_prefix "$steam"
  player_data "$bsm" bsm "$(stats Lustre 4 100 10 1 false 1)"
  share
  rm "$(saves "$steam")"
  player_data "$steam" steam "$(stats Lustre 4 500 60 5 true 1)"

  share

  assert_success
  assert_equal "$(readlink "$(saves "$steam")")" "$shared"
  assert_equal "$(level Lustre)" '{"highScore":500,"maxCombo":60,"maxRank":5,"fullCombo":true,"playCount":2}'
}

@test "a link to another save folder is merged in and repointed, leaving that folder as it was" {
  built_prefix "$bsm"
  player_data "$bsm" bsm "$(stats Lustre 4 1 1 0 false 1)"
  share
  local elsewhere=$BATS_TEST_TMPDIR/elsewhere/pfx
  built_prefix "$elsewhere"
  player_data "$elsewhere" elsewhere "$(stats Lustre 4 999 99 6 true 1)"
  built_prefix "$steam"
  mkdir -p "$(dirname "$(saves "$steam")")"
  ln -s "$(saves "$elsewhere")" "$(saves "$steam")"

  share

  assert_success
  assert_equal "$(readlink "$(saves "$steam")")" "$shared"
  assert_equal "$(level Lustre)" '{"highScore":999,"maxCombo":99,"maxRank":6,"fullCombo":true,"playCount":2}'
  assert_equal "$(jq -r '.localPlayers[0].favoritesLevelIds[0]' "$(saves "$elsewhere")/PlayerData.dat")" elsewhere
}

@test "a shared folder deleted after linking is recreated, so the game can still save" {
  built_prefix "$bsm"
  player_data "$bsm" bsm
  share
  rm -r "$shared"

  share

  assert_success
  assert_dir_exists "$shared"
  assert_dir_exists "$(saves "$bsm")"
}

@test "a prefix that never saved is linked to the shared folder" {
  built_prefix "$bsm"
  built_prefix "$steam"
  player_data "$bsm" bsm

  share

  assert_success
  assert_equal "$(readlink "$(saves "$steam")")" "$shared"
}

@test "an unreadable PlayerData.dat fails the run, keeping the prefix's own folder" {
  built_prefix "$bsm"
  built_prefix "$steam"
  player_data "$bsm" bsm
  share
  rm "$(saves "$steam")"
  mkdir -p "$(saves "$steam")"
  echo '{broken' >"$(saves "$steam")/PlayerData.dat"

  share

  assert_failure
  assert_output --partial "could not merge"
  assert [ ! -L "$(saves "$steam")" ]
  assert_file_exists "$(saves "$steam")/PlayerData.dat"
}

@test "a run that fails partway does not count that prefix's plays twice when it is retried" {
  built_prefix "$bsm"
  built_prefix "$steam"
  player_data "$bsm" bsm "$(stats Lustre 4 100 10 1 false 1)"
  share
  rm "$(saves "$steam")"
  player_data "$steam" steam "$(stats Lustre 4 100 10 1 false 1)"
  mkdir "$(saves "$steam")/unreadable"
  chmod 000 "$(saves "$steam")/unreadable"

  share
  assert_failure
  assert_output --partial "could not copy"
  chmod 755 "$(saves "$steam")/unreadable"
  share

  assert_success
  assert_equal "$(level Lustre)" '{"highScore":100,"maxCombo":10,"maxRank":1,"fullCombo":false,"playCount":2}'
}

@test "saves missing lists or stats sections still merge, keeping sections only one side has" {
  built_prefix "$bsm"
  built_prefix "$steam"
  mkdir -p "$(saves "$bsm")" "$(saves "$steam")"
  echo '{"version":"2.0.28","localPlayers":[{"playerAllOverallStatsData":{"solo":{"timePlayed":3}}}]}' >"$(saves "$bsm")/PlayerData.dat"
  echo '{"version":"2.0.29","localPlayers":[{"playerAllOverallStatsData":{"online":{"timePlayed":5}}}]}' >"$(saves "$steam")/PlayerData.dat"

  share

  assert_success
  assert_equal "$(jq -c '.localPlayers[0].playerAllOverallStatsData' "$shared/PlayerData.dat")" '{"solo":{"timePlayed":3},"online":{"timePlayed":5}}'
  assert_equal "$(jq -c '.localPlayers[0].favoritesLevelIds' "$shared/PlayerData.dat")" '[]'
}
