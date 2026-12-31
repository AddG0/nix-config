# Pauses Safe Eyes while a Hyprland window tagged `game` is open.
{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.wayland.windowManager.hyprland.enable (lib.mkMerge [
  {systemd.user.services.safeeyes-hyprland-game-guard = config.lib.hyprland.startWithHyprland;}
  ((import ./mk-guard.nix {inherit lib pkgs;}).mkGuard {
    name = "hyprland-game";
    description = "Disable Safe Eyes while a window tagged `game` is open";
    runtimeInputs = [config.wayland.windowManager.hyprland.package pkgs.jq pkgs.socat];

    # Catches games that never call gamemode_request_start.
    conditionFn = ''
      condition_active() {
        local count
        # window-rule-applied tags report with a `*` suffix; hand-set ones don't.
        count=$(hyprctl clients -j 2>/dev/null \
          | jq '[.[] | select(.tags | any(rtrimstr("*") == "game"))] | length' 2>/dev/null) || return 1
        [ -n "$count" ] && [ "$count" -gt 0 ]
      }
    '';

    # windowtitle fires constantly; tags are set during map, before openwindow.
    eventLoop = ''
      reconcile

      coalesce_reconcile 1 5 < <(socat -u \
        UNIX-CONNECT:"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" - \
        | grep --line-buffered -E '^(openwindow|closewindow)>>' || true)
    '';
  })
])
