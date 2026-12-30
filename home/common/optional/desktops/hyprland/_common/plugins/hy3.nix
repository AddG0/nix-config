# hy3 i3-style tiling for Hyprland, with a kill bind that asks twice for game windows.
{
  lib,
  pkgs,
  ...
}: let
  inherit (pkgs.hyprlandPlugins) hy3;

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
        exec hyprctl dispatch hy3:killactive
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
      general.layout = "hy3";

      plugin.hy3.enable = true;

      # hy3 Binds
      bindn = [
        ",mouse:272,hy3:focustab,mouse"
      ];
      bind = [
        # Window management
        "SUPERSHIFT,q,exec,${lib.getExe smart-kill}"

        # Groups
        "SUPER,v,hy3:makegroup,v"
        "SUPERSHIFT,v,hy3:makegroup,h"
        "SUPER,s,hy3:changegroup,opposite"
        "SUPER,g,hy3:changegroup,toggletab"

        # Focus
        "SUPER,left,hy3:movefocus,l,warp"
        "SUPER,right,hy3:movefocus,r,warp"
        "SUPER,up,hy3:movefocus,u,warp"
        "SUPER,down,hy3:movefocus,d,warp"
        "SUPER,h,hy3:movefocus,l,warp"
        "SUPER,l,hy3:movefocus,r,warp"
        "SUPER,k,hy3:movefocus,u,warp"
        "SUPER,j,hy3:movefocus,d,warp"

        # Move window
        "SUPERSHIFT,left,hy3:movewindow,l"
        "SUPERSHIFT,right,hy3:movewindow,r"
        "SUPERSHIFT,up,hy3:movewindow,u"
        "SUPERSHIFT,down,hy3:movewindow,d"
        "SUPERSHIFT,h,hy3:movewindow,l"
        "SUPERSHIFT,l,hy3:movewindow,r"
        "SUPERSHIFT,k,hy3:movewindow,u"
        "SUPERSHIFT,j,hy3:movewindow,d"

        # Move to workspace
        "SUPERSHIFT,0,hy3:movetoworkspace,10"
        "SUPERSHIFT,1,hy3:movetoworkspace,1"
        "SUPERSHIFT,2,hy3:movetoworkspace,2"
        "SUPERSHIFT,3,hy3:movetoworkspace,3"
        "SUPERSHIFT,4,hy3:movetoworkspace,4"
        "SUPERSHIFT,5,hy3:movetoworkspace,5"
        "SUPERSHIFT,6,hy3:movetoworkspace,6"
        "SUPERSHIFT,7,hy3:movetoworkspace,7"
        "SUPERSHIFT,8,hy3:movetoworkspace,8"
        "SUPERSHIFT,9,hy3:movetoworkspace,9"
        "SUPERSHIFT,F1,hy3:movetoworkspace,name:F1"
        "SUPERSHIFT,F2,hy3:movetoworkspace,name:F2"
        "SUPERSHIFT,F3,hy3:movetoworkspace,name:F3"
        "SUPERSHIFT,F4,hy3:movetoworkspace,name:F4"
        "SUPERSHIFT,F5,hy3:movetoworkspace,name:F5"
        "SUPERSHIFT,F6,hy3:movetoworkspace,name:F6"
        "SUPERSHIFT,F7,hy3:movetoworkspace,name:F7"
        "SUPERSHIFT,F8,hy3:movetoworkspace,name:F8"
        "SUPERSHIFT,F9,hy3:movetoworkspace,name:F9"
        "SUPERSHIFT,F10,hy3:movetoworkspace,name:F10"
        "SUPERSHIFT,F11,hy3:movetoworkspace,name:F11"
        "SUPERSHIFT,F12,hy3:movetoworkspace,name:F12"
      ];
    };
  };
}
