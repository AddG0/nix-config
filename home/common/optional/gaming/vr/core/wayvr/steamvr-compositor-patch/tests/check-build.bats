# The REAL build check that rebuilds run, given fixture builds.
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert

setup() {
  file=$BATS_TEST_TMPDIR/vrcompositor
  printf 'unpatched build' >"$BATS_TEST_TMPDIR/unpatched"
  printf 'patched build' >"$BATS_TEST_TMPDIR/patched"
  unpatched_sha256=$(sha256sum "$BATS_TEST_TMPDIR/unpatched" | cut -d' ' -f1)
  patched_sha256=$(sha256sum "$BATS_TEST_TMPDIR/patched" | cut -d' ' -f1)
  export unpatched_sha256 patched_sha256
}

check() {
  run bash -euo pipefail "$checkBuild" "$file"
}

@test "says to remove or update the patch once SteamVR is a build it does not know" {
  printf 'a newer SteamVR' >"$file"

  check

  assert_success
  assert_output --partial "no longer the 2.19.6 build"
  assert_output --partial "SteamVR-for-Linux#1078"
  assert_output --partial "remove home/common/optional/gaming/vr/core/wayvr/steamvr-compositor-patch"
  assert_output --partial "update its offset and hashes"
}

@test "stays quiet on the unpatched and the patched build" {
  cp "$BATS_TEST_TMPDIR/unpatched" "$file"
  check
  assert_success
  assert_output ""

  cp "$BATS_TEST_TMPDIR/patched" "$file"
  check
  assert_success
  assert_output ""
}

@test "stays quiet when SteamVR is not installed" {
  check

  assert_success
  assert_output ""
}
