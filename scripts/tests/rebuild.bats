# The REAL rebuild.sh choosing which config to activate on a --target, against fake ssh, just, nix and hostname.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert

  export OUT=$BATS_TEST_TMPDIR
  mkdir -p "$OUT/scripts" "$OUT/bin"
  cp "$rebuild" "$OUT/scripts/rebuild.sh"
  cp "$helpers" "$OUT/scripts/helpers.sh"

  stub ssh 'echo "$*" >>"$OUT/ssh.log"; echo thor'
  stub just 'echo "$*" >>"$OUT/just.log"'
  stub nix 'echo "$*" >>"$OUT/nix.log"; echo /nix/store/fake-system'
  stub hostname 'echo demon'
  stub uname 'echo Linux'
  unset NOM USE_NH
  export PATH="$OUT/bin:$PATH"
  cd "$OUT"
}

stub() {
  printf '#!%s\n%s\n' "$BASH" "$2" >"$OUT/bin/$1"
  chmod +x "$OUT/bin/$1"
}

built_config() {
  grep -o 'nixosConfigurations\.[^.]*' "$OUT/nix.log" | cut -d. -f2
}

@test "a target without a host builds the target's own config without asking" {
  run bash scripts/rebuild.sh -m build -r addg@thor "" </dev/null
  assert_success
  refute_output --partial "anyway?"
  assert_equal "$(built_config)" thor
  assert_equal "$(cat "$OUT/just.log")" "trust-remote addg thor"
}

@test "a target whose hostname matches the host builds without asking" {
  run bash scripts/rebuild.sh -m build -r addg@thor thor </dev/null
  assert_success
  refute_output --partial "anyway?"
  assert_equal "$(built_config)" thor
  assert_equal "$(cat "$OUT/just.log")" "trust-remote addg thor"
}

@test "a target whose hostname differs from the host stops on the default answer, before touching the target" {
  run bash scripts/rebuild.sh -m build -r addg@thor freya <<<""
  assert_failure
  assert_output --partial "addg@thor is thor, not freya. Activate freya on it anyway?"
  assert [ ! -e "$OUT/nix.log" ]
  assert [ ! -e "$OUT/just.log" ]
}

@test "a target whose hostname differs from the host builds that host once confirmed" {
  run bash scripts/rebuild.sh -m build -r addg@thor freya <<<"y"
  assert_success
  assert_equal "$(built_config)" freya
  assert_equal "$(cat "$OUT/just.log")" "trust-remote addg thor"
}

@test "a target whose hostname cannot be read stops the rebuild" {
  stub ssh 'exit 255'
  run bash scripts/rebuild.sh -m build -r addg@thor freya </dev/null
  assert_failure
  assert_output --partial "Could not read the hostname of addg@thor"
  assert [ ! -e "$OUT/nix.log" ]
}

@test "no target and no host builds this machine's config" {
  run bash scripts/rebuild.sh -m build "" </dev/null
  assert_success
  assert_equal "$(built_config)" demon
  assert [ ! -e "$OUT/ssh.log" ]
}
