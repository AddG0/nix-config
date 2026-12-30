# Runs the real Hyprland/niri policies against a fake compositor CLI and the real KWin script against a fake KWin.
{
  harness,
  pkgs,
  ...
}: let
  # The policy as default.nix builds it: the backend's functions, then policy.sh.
  policy = backend: pkgs.writeText "game-fullscreen-${baseNameOf backend}" (builtins.readFile backend + builtins.readFile ../policy.sh);
in
  harness.bats "game-fullscreen-test" [./hyprland.bats ./niri.bats ./kwin.bats] {
    nativeBuildInputs = [pkgs.coreutils pkgs.gnugrep pkgs.jq pkgs.nodejs];
    hyprland_policy = "${policy ../hyprland.sh}";
    niri_policy = "${policy ../niri.sh}";
    kwin_script = "${../kwin/contents/code/main.js}";
    kwin_harness = "${./kwin-harness.js}";
  }
