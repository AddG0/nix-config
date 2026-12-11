# Runs the REAL ../patch.sh and ../check-build.sh against small fixture builds standing in for vrcompositor; the cases are in ./patch.bats and ./check-build.bats.
{harness, ...}:
harness.bats "steamvr-compositor-patch-test" [./patch.bats ./check-build.bats] {
  patcher = "${../patch.sh}";
  checkBuild = "${../check-build.sh}";
}
