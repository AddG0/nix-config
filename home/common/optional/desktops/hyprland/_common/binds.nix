# Hyprland keybinds, with the helper scripts they call (reload, pin-aware fullscreen).
{
  config,
  lib,
  pkgs,
  ...
}: let
  wpctl = "${pkgs.wireplumber}/bin/wpctl";

  # SUPER+SHIFT+R: `hyprctl reload`, then `desktop.session.reload.commands`.
  reloadScript = pkgs.writeShellApplication {
    name = "hypr-reload";
    runtimeInputs = with pkgs; [hyprland];
    text = ''
      hyprctl reload
      ${lib.concatStringsSep "\n" (
        lib.attrValues config.desktop.session.reload.commands
      )}
    '';
  };
  # Hyprland silently refuses fullscreen on pinned windows, so unpin first and re-pin on exit.
  smart-fullscreen = pkgs.writeShellScriptBin "hypr-smart-fullscreen" ''
    set -eu
    target="''${1:?usage: hypr-smart-fullscreen <1|2>}"

    state_dir="''${XDG_RUNTIME_DIR:-/tmp}/hypr-fs-repin"
    mkdir -p "$state_dir"

    win=$(${pkgs.hyprland}/bin/hyprctl activewindow -j)
    addr=$(printf '%s' "$win" | ${pkgs.jq}/bin/jq -r '.address')
    pinned=$(printf '%s' "$win" | ${pkgs.jq}/bin/jq -r '.pinned')
    fs=$(printf '%s' "$win" | ${pkgs.jq}/bin/jq -r '.fullscreen')
    marker="$state_dir/$addr"

    if [ "$fs" = "$target" ]; then
      # already at target — exit fullscreen, repin if we unpinned earlier
      if [ -e "$marker" ]; then
        ${pkgs.hyprland}/bin/hyprctl --batch "dispatch fullscreenstate 0 -1 ; dispatch pin address:$addr"
        rm -f "$marker"
      else
        ${pkgs.hyprland}/bin/hyprctl dispatch fullscreenstate "0 -1"
      fi
    elif [ "$fs" != "0" ]; then
      # fullscreen at a different mode — just switch modes, leave pin alone
      ${pkgs.hyprland}/bin/hyprctl dispatch fullscreenstate "$target -1"
    else
      # not fullscreen — unpin if needed, then fullscreen
      if [ "$pinned" = "true" ]; then
        touch "$marker"
        ${pkgs.hyprland}/bin/hyprctl --batch "dispatch pin address:$addr ; dispatch fullscreenstate $target -1"
      else
        ${pkgs.hyprland}/bin/hyprctl dispatch fullscreenstate "$target -1"
      fi
    fi
  '';
in {
  config.wayland.windowManager.hyprland.settings = {
    # Mouse
    bindm = [
      "SUPER,mouse:272,movewindow" # left button
      "SUPER,mouse:273,resizewindow" # right button
      "SUPERCTRL,mouse:272,resizewindow" # one-finger resize on a trackpad
    ];

    # Resize / volume (hold to repeat)
    binde = [
      "Control_L&Shift_L&Alt_L,h,resizeactive,-15 0"
      "Control_L&Shift_L&Alt_L,j,resizeactive,0 15"
      "Control_L&Shift_L&Alt_L,k,resizeactive,0 -15"
      "Control_L&Shift_L&Alt_L,l,resizeactive,15 0"
      ",XF86AudioRaiseVolume,exec,${wpctl} set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"
      ",XF86AudioLowerVolume,exec,${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-"
    ];

    # Mute (bindl also works on the lock screen)
    bindl = [
      ",XF86AudioMute,exec,${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle"
      ",XF86AudioMicMute,exec,${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
    ];

    # Key Binds
    bind = [
      # Quick launch
      "SUPER,Return,exec,$term"
      "CTRL_ALT,v,exec,$term $EDITOR"

      # Mic toggle (sound cue handled by mic-mute-sound.nix daemon)
      "SUPER,m,exec,${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle"

      # Media controls
      ",XF86AudioPlay,exec,playerctl --ignore-player=firefox,chromium,brave play-pause"
      ",XF86AudioNext,exec,playerctl --ignore-player=firefox,chromium,brave next"
      ",XF86AudioPrev,exec,playerctl --ignore-player=firefox,chromium,brave previous"

      # Window management
      "SUPER,f,exec,${smart-fullscreen}/bin/hypr-smart-fullscreen 1" # maximize, keeps the bar
      "SUPERSHIFT,F,exec,${smart-fullscreen}/bin/hypr-smart-fullscreen 2" # true fullscreen
      "SUPER,b,togglefloating"
      "SUPERSHIFT,p,pin,active" # show on every workspace

      # Window groups
      "SUPER,apostrophe,changegroupactive,f" # next tab
      "SUPERSHIFT,apostrophe,changegroupactive,b" # previous tab

      # Workspace management
      "SUPER,0,workspace,10"
      "SUPER,1,workspace,1"
      "SUPER,2,workspace,2"
      "SUPER,3,workspace,3"
      "SUPER,4,workspace,4"
      "SUPER,5,workspace,5"
      "SUPER,6,workspace,6"
      "SUPER,7,workspace,7"
      "SUPER,8,workspace,8"
      "SUPER,9,workspace,9"
      "SUPER,F1,workspace,name:F1"
      "SUPER,F2,workspace,name:F2"
      "SUPER,F3,workspace,name:F3"
      "SUPER,F4,workspace,name:F4"
      "SUPER,F5,workspace,name:F5"
      "SUPER,F6,workspace,name:F6"
      "SUPER,F7,workspace,name:F7"
      "SUPER,F8,workspace,name:F8"
      "SUPER,F9,workspace,name:F9"
      "SUPER,F10,workspace,name:F10"
      "SUPER,F11,workspace,name:F11"
      "SUPER,F12,workspace,name:F12"

      # Special workspace
      "SUPER,y,togglespecialworkspace"
      "SUPERSHIFT,y,movetoworkspace,special"

      # Move workspace to monitor
      "SUPERCTRL,left,movecurrentworkspacetomonitor,l"
      "SUPERCTRL,right,movecurrentworkspacetomonitor,r"
      "SUPERCTRL,up,movecurrentworkspacetomonitor,u"
      "SUPERCTRL,down,movecurrentworkspacetomonitor,d"
      "SUPERCTRL,h,movecurrentworkspacetomonitor,l"
      "SUPERCTRL,l,movecurrentworkspacetomonitor,r"
      "SUPERCTRL,k,movecurrentworkspacetomonitor,u"
      "SUPERCTRL,j,movecurrentworkspacetomonitor,d"

      # Exit is deliberately awkward to reach: a finger-slip into logout is unrecoverable.
      "SUPERCTRLSHIFTALT,delete,exit,"
      "SUPERSHIFT,r,exec,${lib.getExe reloadScript}"

      # Monitor focus
      "SUPER,comma,focusmonitor,l"
      "SUPER,period,focusmonitor,r"

      # Screenshot binds live in ./screenshots, beside the script they run.
    ];
  };
}
