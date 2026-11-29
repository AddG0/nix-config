# The default compat tool over a fake GE-Proton tree: Steam's game start gets the chain, nothing else does, and the
# tree still reads as GE-Proton. Stub wrappers append their names to $CHAIN; the fake proton writes its arguments to $ARGV.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert

  export CHAIN=$BATS_TEST_TMPDIR/chain
  export ARGV=$BATS_TEST_TMPDIR/argv
  export FAKE_PROTON=$BATS_TEST_TMPDIR/proton
  printf '#!/bin/sh\necho proton >>"$CHAIN"\nprintf "%%s\\n" "$@" >"$ARGV"\n' >"$FAKE_PROTON"
  chmod +x "$FAKE_PROTON"
  unset STEAM_GAME_CHAIN
}

@test "Steam's game start runs the game-defaults chain, then GE-Proton with Steam's verb and command" {
  run "$compatTool/proton" waitforexitandrun "/games/Party Animals.exe" -windowed
  assert_success
  assert_equal "$(paste -sd' ' "$CHAIN")" "game-defaults proton"
  assert_equal "$(cat "$ARGV")" "$(printf '%s\n' waitforexitandrun "/games/Party Animals.exe" -windowed)"
}

@test "Steam's path lookups reach GE-Proton without the chain" {
  run "$compatTool/proton" getcompatpath /home/user/file
  assert_success
  assert_equal "$(paste -sd' ' "$CHAIN")" "proton"
}

@test "a plain run, as BakkesMod's injector does, reaches GE-Proton without the chain" {
  run "$compatTool/proton" run /bakkes/BakkesMod.exe
  assert_success
  assert_equal "$(paste -sd' ' "$CHAIN")" "proton"
}

@test "a game whose launch options already ran the chain is not wrapped again" {
  STEAM_GAME_CHAIN=1 run "$compatTool/proton" waitforexitandrun /games/rl.exe
  assert_success
  assert_equal "$(paste -sd' ' "$CHAIN")" "proton"
}

@test "the tree keeps GE-Proton's manifest and files, so tools reading a Proton install find them" {
  assert [ -e "$compatTool/files/bin/wine" ]
  run cat "$compatTool/toolmanifest.vdf"
  assert_line --partial '"require_tool_appid" "4183110"'
  assert_line --partial '"commandline" "/proton %verb%"'
}

@test "Steam lists the tool under its own name, not GE-Proton's" {
  run cat "$compatTool/compatibilitytool.vdf"
  assert_line --partial '"GE-Proton-defaults"'
  refute_line --partial '"GE-Proton" {}'
}
