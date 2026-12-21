# Runs the screenshot script's REAL capture-state.jq over fixture hyprctl batch replies, and the REAL script against its single-instance lock.
{
  pkgs,
  harness,
  ...
}:
harness.bats "screenshots-test" [./capture-state.bats ./single-instance.bats] {
  nativeBuildInputs = [pkgs.jq pkgs.util-linux];
  captureState = ../capture-state.jq;
  screenshot = pkgs.lib.getExe (import ../screenshot.nix {
    inherit pkgs;
    colors = {
      base00 = "1e1e2e";
      base0D = "89b4fa";
    };
  });
}
