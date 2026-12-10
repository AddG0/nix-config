# The REAL write-image.sh choosing whether and how to write an image, against fake lsblk, sudo, dd and zstd.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert

  export OUT=$BATS_TEST_TMPDIR
  mkdir -p "$OUT/scripts" "$OUT/bin"
  cp "$writeImage" "$OUT/scripts/write-image.sh"
  cp "$helpers" "$OUT/scripts/helpers.sh"

  export FAKE_TRAN=usb FAKE_SIZE=128000000000 FAKE_MOUNTS=""
  stub lsblk '
    case "$1" in
    -dno) [ "$2" = TRAN ] && echo "$FAKE_TRAN" || echo "$FAKE_TRAN SDDR-113" ;;
    -dbno) echo "$FAKE_SIZE" ;;
    -no) printf "%b" "$FAKE_MOUNTS" ;;
    *) echo "sdz 119.1G SDDR-113 usb" ;;
    esac'
  stub sudo '"$@"'
  stub dd '
    for arg; do case $arg in if=*) exec <"${arg#if=}" ;; of=*) echo "${arg#of=}" >"$OUT/dd-target" ;; esac; done
    cat >"$OUT/written"'
  stub zstd '[ "$1" = -dc ] && tr a-z A-Z <"$2"'
  export PATH="$OUT/bin:$PATH"
  cd "$OUT"
}

stub() {
  printf '#!%s\n%s\n' "$BASH" "$2" >"$OUT/bin/$1"
  chmod +x "$OUT/bin/$1"
}

@test "an SD image is decompressed onto the drive once confirmed" {
  echo "sd image" >heimdall.img.zst
  run bash scripts/write-image.sh heimdall.img.zst /dev/sdz <<<y
  assert_success
  assert_equal "$(cat "$OUT/written")" "SD IMAGE"
  assert_equal "$(cat "$OUT/dd-target")" /dev/sdz
}

@test "an ISO is written to the drive as it is" {
  echo "installer" >installer.iso
  run bash scripts/write-image.sh installer.iso /dev/sdz <<<y
  assert_success
  assert_equal "$(cat "$OUT/written")" installer
}

@test "the default answer writes nothing" {
  echo "sd image" >heimdall.img.zst
  run bash scripts/write-image.sh heimdall.img.zst /dev/sdz <<<""
  assert_failure
  assert_output --partial "Nothing was written."
  assert [ ! -e "$OUT/written" ]
}

@test "a drive that is not USB is refused before asking" {
  echo "sd image" >heimdall.img.zst
  FAKE_TRAN=nvme run bash scripts/write-image.sh heimdall.img.zst /dev/sdz <<<y
  assert_failure
  assert_output --partial "is not a USB drive"
  assert [ ! -e "$OUT/written" ]
}

@test "a card reader with no card is refused with the replug hint" {
  echo "sd image" >heimdall.img.zst
  FAKE_SIZE=0 run bash scripts/write-image.sh heimdall.img.zst /dev/sdz <<<y
  assert_failure
  assert_output --partial "replug it with the card already in"
  assert [ ! -e "$OUT/written" ]
}

@test "a drive with a mounted partition is refused" {
  echo "sd image" >heimdall.img.zst
  FAKE_MOUNTS='\n/run/media/addg/FIRMWARE\n' run bash scripts/write-image.sh heimdall.img.zst /dev/sdz <<<y
  assert_failure
  assert_output --partial "has mounted partitions"
  assert [ ! -e "$OUT/written" ]
}

@test "a missing image stops before looking for drives" {
  run bash scripts/write-image.sh result-sd/sd-image/nothing.img.zst /dev/sdz <<<y
  assert_failure
  assert_output --partial "build one first"
  assert [ ! -e "$OUT/written" ]
}
