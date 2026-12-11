# The REAL patcher, given a fixture build: a jne whose rel32 low byte 0x81 becomes 0x76, at offset 4.
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert
bats_load_library bats-file

setup() {
  dir=$BATS_TEST_TMPDIR/SteamVR/bin/linux64
  mkdir -p "$dir"
  file=$dir/vrcompositor
  unpatched=$BATS_TEST_TMPDIR/unpatched
  patched=$BATS_TEST_TMPDIR/patched
  printf 'AB\x0f\x85\x81\x03\x00\x00CD' >"$unpatched"
  printf 'AB\x0f\x85\x76\x03\x00\x00CD' >"$patched"
  unpatched_sha256=$(sha256sum "$unpatched" | cut -d' ' -f1)
  patched_sha256=$(sha256sum "$patched" | cut -d' ' -f1)
  export unpatched_sha256 patched_sha256 offset=0x4 patched_byte=76
}

# As writeShellApplication runs it, on a file Steam finished writing a while ago unless a test says otherwise.
patch() {
  [ ! -e "$file" ] || [ -n "${just_written:-}" ] || touch -d '1 minute ago' "$file"
  run bash -euo pipefail "$patcher" "$file"
}

@test "waits for a file Steam has just written to settle before patching it" {
  install -m 0755 "$unpatched" "$file"
  just_written=1
  start=$(date +%s)

  patch

  assert_success
  assert_files_equal "$file" "$patched"
  [ $(($(date +%s) - start)) -ge 4 ]
}

@test "patches the known unpatched build to the known patched bytes, keeping its mode" {
  install -m 0755 "$unpatched" "$file"

  patch

  assert_success
  assert_output --partial "patched $file"
  assert_files_equal "$file" "$patched"
  assert_equal "$(stat -c %a "$file")" 755
  assert_equal "$(ls "$dir")" vrcompositor
}

@test "leaves an already patched build untouched" {
  install -m 0755 "$patched" "$file"
  touch -d '1 minute ago' "$file"
  before=$(stat -c '%i %Y' "$file")

  patch

  assert_success
  assert_output --partial "already patched"
  assert_equal "$(stat -c '%i %Y' "$file")" "$before"
}

@test "skips an unknown build without writing, pointing at the issue" {
  printf 'a newer SteamVR' >"$file"
  cp "$file" "$BATS_TEST_TMPDIR/unknown"

  patch

  assert_success
  assert_output --partial "unknown build"
  assert_output --partial "SteamVR-for-Linux#1078"
  assert_files_equal "$file" "$BATS_TEST_TMPDIR/unknown"
}

@test "does nothing when SteamVR is not installed" {
  patch

  assert_success
  assert_output --partial "does not exist"
  assert_file_not_exists "$file"
}

@test "fails and keeps the original when the written byte does not give the patched build" {
  install -m 0755 "$unpatched" "$file"
  export offset=0x5

  patch

  assert_failure
  assert_output --partial "left unpatched"
  assert_files_equal "$file" "$unpatched"
  assert_equal "$(ls "$dir")" vrcompositor
}
