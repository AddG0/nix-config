# Runs the REAL ../merge-settings.sh against fixture steamvr.vrsettings files; the cases are in ./merge-settings.bats.
{
  harness,
  pkgs,
  ...
}:
harness.bats "steamvr-settings-merge-test" [./merge-settings.bats] {
  nativeBuildInputs = [pkgs.jq pkgs.diffutils];
  merge = "${../merge-settings.sh}";
}
