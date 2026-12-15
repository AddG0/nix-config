# Runs the screenshot script's REAL capture-state.jq over fixture hyprctl batch replies; cases in ./capture-state.bats.
{
  pkgs,
  harness,
  ...
}:
harness.bats "screenshots-test" [./capture-state.bats] {
  nativeBuildInputs = [pkgs.jq];
  captureState = ../capture-state.jq;
}
