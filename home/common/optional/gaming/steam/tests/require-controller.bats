# require-controller against fixture /proc/bus/input/devices files, each holding a physical pad plus Steam Input's pad.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert
}

@test "launches straight away with a Bluetooth pad and Steam Input's pad" {
  run "$requireControllerBluetooth" echo launched
  assert_success
  assert_output launched
}

@test "launches straight away with a USB pad and Steam Input's pad" {
  run "$requireControllerUsb" echo launched
  assert_success
  assert_output launched
}
