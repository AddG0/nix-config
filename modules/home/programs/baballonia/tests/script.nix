# Runs the REAL ../steamvr-session.sh, the programs.baballonia service, with fake baballonia and pidwait commands; the cases are in ./steamvr-session.bats.
{harness, ...}:
harness.bats "baballonia-steamvr-session-test" [./steamvr-session.bats] {
  session = "${../steamvr-session.sh}";
}
