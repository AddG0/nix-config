# Runs a game inside gamescope (Valve's nested compositor) at the size game-output resolved.
# `wrappers = [gamemoderun] ++ gamescope;` (gamescopeHdr for HDR); skip for EAC, the Steam overlay and PROTON_ENABLE_WAYLAND titles.
{
  lib,
  pkgs,
}: {hdr}: extraArgs:
lib.singleton (lib.getExe (pkgs.writeShellApplication {
  name = "gamescope-game";
  runtimeInputs = [pkgs.gamescope];
  # GAME_OUTPUT_* arrive from game-output's environment.
  excludeShellChecks = ["SC2153"];
  # Wayland backend on purpose: SDL freezes until resize on Hyprland+NVIDIA; `env -u WAYLAND_DISPLAY` if gamescope#1396 returns.
  text = ''
    # Unset inside the gamescope session, which already does this job; a nested
    # instance would die anyway (gamescope lacks wp_viewporter/wl_subcompositor).
    [ -n "''${GAME_OUTPUT_W:-}" ] || exec "$@"

    hdr_arg=()
    ${lib.optionalString hdr ''[ "$GAME_OUTPUT_HDR" = 1 ] && hdr_arg=(--hdr-enabled)''}

    exec gamescope -W "$GAME_OUTPUT_W" -H "$GAME_OUTPUT_H" \
      -w "$GAME_OUTPUT_W" -h "$GAME_OUTPUT_H" -r "$GAME_OUTPUT_R" -f \
      "''${hdr_arg[@]}" ${lib.escapeShellArgs extraArgs} -- "$@"
  '';
}))
