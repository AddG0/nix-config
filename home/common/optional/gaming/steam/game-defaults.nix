# `game-defaults [--gamescope] %command%` gives an unlisted game the listed-game wrapper chain.
{
  lib,
  pkgs,
  gameOutput,
  gamemoderun,
  gamescope,
  gpuOffload,
}:
pkgs.writeShellApplication {
  name = "game-defaults";
  text = ''
    extra=()
    if [ "''${1:-}" = --gamescope ]; then
      extra=(${lib.escapeShellArgs gamescope})
      shift
    fi
    exec ${lib.escapeShellArgs [gameOutput gamemoderun]} "''${extra[@]}" ${lib.escapeShellArgs gpuOffload} "$@"
  '';
}
