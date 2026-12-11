# Runs the REAL ../merge-settings.sh, shared by the settings options of apps that rewrite their own JSON, against fixture settings files; the cases are in ./merge-settings.bats.
{
  harness,
  pkgs,
  ...
}:
harness.bats "json-settings-merge-test" [./merge-settings.bats] {
  nativeBuildInputs = [pkgs.jq];
  merge = "${../merge-settings.sh}";
}
