# gamescope-set-display's picker queries against a fake /sys/class/drm in $DRM_ROOT.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert

  export DRM_ROOT=$BATS_TEST_TMPDIR/drm HOME=$BATS_TEST_TMPDIR/home
  mkdir -p "$DRM_ROOT/card1-HDMI-A-1" "$DRM_ROOT/card1/device" "$BATS_TEST_TMPDIR/drivers/nvidia"
  echo connected >"$DRM_ROOT/card1-HDMI-A-1/status"
  printf 'samsung-edid' >"$DRM_ROOT/card1-HDMI-A-1/edid"
  ln -s "$BATS_TEST_TMPDIR/drivers/nvidia" "$DRM_ROOT/card1/device/driver"
  id="edid:$(sha256sum <"$DRM_ROOT/card1-HDMI-A-1/edid" | cut -c1-12)"
}

@test "caps reports VRR when modetest output is longer than a pipe buffer" {
  run "$setDisplay" --caps "$id"
  assert_success
  assert_output "vrr=1 hdr=0"
}
