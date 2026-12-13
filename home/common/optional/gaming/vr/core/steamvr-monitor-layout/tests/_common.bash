# Setup shared by every layout suite; script.nix passes its path as $common.
#   $RUNNING        the processes running now, one name per line
#   $COMMANDS       every compositor command sent, one per line
#   $HELD_COMMANDS  the ones sent while the VR layout was held
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert
bats_load_library bats-file

export RUNNING=$BATS_TEST_TMPDIR/running COMMANDS=$BATS_TEST_TMPDIR/commands
export HELD_COMMANDS=$BATS_TEST_TMPDIR/held-commands
export XDG_RUNTIME_DIR=$BATS_TEST_TMPDIR/run
mkdir -p "$XDG_RUNTIME_DIR"
: >"$RUNNING"
: >"$COMMANDS"
: >"$HELD_COMMANDS"
