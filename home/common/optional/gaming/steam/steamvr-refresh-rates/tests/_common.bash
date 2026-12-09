# Setup shared by every watcher suite; script.nix passes its path as $common.
#   $OPENED    files opened in SteamVR's bin/linux64, one per line
#   $LAUNCHED  processes that start once the watch is up, for $RUNS_FOR seconds
#   $RUNNING   the processes running now, one name per line
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert
bats_load_library bats-file

export XDG_CONFIG_HOME=$BATS_TEST_TMPDIR/config
export EXPECTED_BIN=$BATS_TEST_TMPDIR/SteamVR/bin/linux64
export OPENED=$BATS_TEST_TMPDIR/opened RUNNING=$BATS_TEST_TMPDIR/running COMMANDS=$BATS_TEST_TMPDIR/commands
export HELD_COMMANDS=$BATS_TEST_TMPDIR/held-commands
export RUNS_FOR=1
export XDG_RUNTIME_DIR=$BATS_TEST_TMPDIR/run
mkdir -p "$XDG_RUNTIME_DIR"
held=$XDG_RUNTIME_DIR/steamvr-refresh-rates.held
mkdir -p "$XDG_CONFIG_HOME/openvr"
printf '{"runtime": ["%s"]}\n' "$BATS_TEST_TMPDIR/SteamVR" >"$XDG_CONFIG_HOME/openvr/openvrpaths.vrpath"
: >"$OPENED"
: >"$RUNNING"
: >"$COMMANDS"
: >"$HELD_COMMANDS"

opens() { printf '%s\n' "$@" >>"$OPENED"; }
