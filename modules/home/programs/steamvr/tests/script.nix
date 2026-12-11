# Runs the REAL ../register-autolaunch.sh and ../register-driver.sh against fixture SteamVR config files; the cases are in the .bats files.
{
  harness,
  pkgs,
  ...
}:
harness.bats "steamvr-register-test" [./register-autolaunch.bats ./register-driver.bats] {
  nativeBuildInputs = [pkgs.jq];
  register_autolaunch = "${../register-autolaunch.sh}";
  register_driver = "${../register-driver.sh}";
}
