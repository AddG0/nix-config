# hy3 i3-style tiling for Hyprland, with a kill bind that asks twice for game windows.
{
  lib,
  pkgs,
  ...
}: let
  inherit (pkgs.hyprlandPlugins) hy3;
  inherit (lib.custom.hyprland) bind exec toLua;
  hyprLib = import ../lib.nix {inherit lib;};

  # Looked up on each keypress: Hyprland loads the plugin only after the config's first pass.
  hy3Dsp = name: args:
    lib.generators.mkLuaInline "function() hl.plugin.hy3.${name}(${lib.concatMapStringsSep ", " toLua args})() end";

  # A game's pointer grab makes a stray SUPER+SHIFT+Q unrecoverable, so `game`-tagged windows need the chord twice.
  smart-kill = pkgs.writeShellApplication {
    name = "hypr-smart-kill";
    runtimeInputs = with pkgs; [hyprland jq libnotify coreutils findutils];
    text = ''
      timeout=''${HYPR_KILL_CONFIRM_SECONDS:-3}
      win=$(hyprctl activewindow -j)
      armed="''${XDG_RUNTIME_DIR:-/tmp}/hypr-kill-armed-$(jq -r .address <<<"$win")"

      # Rule-applied tags carry a `*` suffix, so match on the prefix.
      if ! jq -e '.tags | any(startswith("game"))' <<<"$win" >/dev/null ||
        [ -n "$(find "$armed" -newermt "-$timeout seconds" 2>/dev/null)" ]; then
        rm -f "$armed"
        exec hyprctl dispatch 'hl.plugin.hy3.kill_active()'
      fi

      touch "$armed"
      notify-send --app-name hypr-smart-kill --icon dialog-warning \
        --expire-time $((timeout * 1000)) \
        "Kill $(jq -r .title <<<"$win")?" \
        "Press SUPER+SHIFT+Q again within ''${timeout}s"
    '';
  };
in {
  wayland.windowManager.hyprland = {
    plugins = [hy3];
    settings = {
      config.general.layout = "hy3";

      bind =
        [
          # Window management
          (bind "SUPER + SHIFT + q" (exec (lib.getExe smart-kill)))

          # Groups
          (bind "SUPER + v" (hy3Dsp "make_group" ["v"]))
          (bind "SUPER + SHIFT + v" (hy3Dsp "make_group" ["h"]))
          (bind "SUPER + s" (hy3Dsp "change_group" ["opposite"]))
          (bind "SUPER + g" (hy3Dsp "change_group" ["toggletab"]))
        ]
        # Focus
        ++ lib.mapAttrsToList (key: direction: bind "SUPER + ${key}" (hy3Dsp "move_focus" [direction {warp = true;}])) hyprLib.directionKeys
        # Move window
        ++ lib.mapAttrsToList (key: direction: bind "SUPER + SHIFT + ${key}" (hy3Dsp "move_window" [direction])) hyprLib.directionKeys
        # Move to workspace
        ++ map ({
          key,
          workspace,
        }:
          bind "SUPER + SHIFT + ${key}" (hy3Dsp "move_to_workspace" [workspace]))
        hyprLib.workspaceKeys;
    };
  };
}
