# Hyprland keybinds, with the helper scripts they call (reload, pin-aware fullscreen).
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib.custom.hyprland) bind bindWith dsp exec;
  hyprLib = import ./lib.nix {inherit lib;};
  repeating = bindWith {repeating = true;};
  locked = bindWith {locked = true;};
  mouse = bindWith {mouse = true;};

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
    client=$(printf '%s' "$win" | ${pkgs.jq}/bin/jq -r '.fullscreenClient')
    marker="$state_dir/$addr"

    # $1 = the new mode; the state the app itself sees stays as it is.
    set_mode() { echo "dispatch hl.dsp.window.fullscreen_state({ internal = $1, client = $client })"; }
    toggle_pin="dispatch hl.dsp.window.pin({ action = \"toggle\", window = \"address:$addr\" })"

    if [ "$fs" = "$target" ]; then
      # already at target — exit fullscreen, repin if we unpinned earlier
      if [ -e "$marker" ]; then
        ${pkgs.hyprland}/bin/hyprctl --batch "$(set_mode 0) ; $toggle_pin"
        rm -f "$marker"
      else
        ${pkgs.hyprland}/bin/hyprctl --batch "$(set_mode 0)"
      fi
    elif [ "$fs" != "0" ]; then
      # fullscreen at a different mode — just switch modes, leave pin alone
      ${pkgs.hyprland}/bin/hyprctl --batch "$(set_mode "$target")"
    else
      # not fullscreen — unpin if needed, then fullscreen
      if [ "$pinned" = "true" ]; then
        touch "$marker"
        ${pkgs.hyprland}/bin/hyprctl --batch "$toggle_pin ; $(set_mode "$target")"
      else
        ${pkgs.hyprland}/bin/hyprctl --batch "$(set_mode "$target")"
      fi
    fi
  '';
in {
  wayland.windowManager.hyprland.settings.bind =
    [
      # Mouse
      (mouse "SUPER + mouse:272" (dsp "window.drag" null)) # left button
      (mouse "SUPER + mouse:273" (dsp "window.resize" null)) # right button
      (mouse "SUPER + CTRL + mouse:272" (dsp "window.resize" null)) # one-finger resize on a trackpad

      # Resize / volume (hold to repeat)
      (repeating "CTRL + SHIFT + ALT + h" (dsp "window.resize" {
        x = -15;
        y = 0;
        relative = true;
      }))
      (repeating "CTRL + SHIFT + ALT + j" (dsp "window.resize" {
        x = 0;
        y = 15;
        relative = true;
      }))
      (repeating "CTRL + SHIFT + ALT + k" (dsp "window.resize" {
        x = 0;
        y = -15;
        relative = true;
      }))
      (repeating "CTRL + SHIFT + ALT + l" (dsp "window.resize" {
        x = 15;
        y = 0;
        relative = true;
      }))
      (repeating "XF86AudioRaiseVolume" (exec "${wpctl} set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"))
      (repeating "XF86AudioLowerVolume" (exec "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-"))

      # Mute (also works on the lock screen)
      (locked "XF86AudioMute" (exec "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle"))
      (locked "XF86AudioMicMute" (exec "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle"))

      # Quick launch
      (bind "SUPER + Return" (exec "ghostty"))
      (bind "CTRL + ALT + v" (exec "ghostty $EDITOR"))

      # Mic toggle (sound cue handled by mic-mute-sound.nix daemon)
      (bind "SUPER + m" (exec "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle"))

      # Media controls
      (bind "XF86AudioPlay" (exec "playerctl --ignore-player=firefox,chromium,brave play-pause"))
      (bind "XF86AudioNext" (exec "playerctl --ignore-player=firefox,chromium,brave next"))
      (bind "XF86AudioPrev" (exec "playerctl --ignore-player=firefox,chromium,brave previous"))

      # Window management
      (bind "SUPER + f" (exec "${smart-fullscreen}/bin/hypr-smart-fullscreen 1")) # maximize, keeps the bar
      (bind "SUPER + SHIFT + f" (exec "${smart-fullscreen}/bin/hypr-smart-fullscreen 2")) # true fullscreen
      (bind "SUPER + b" (dsp "window.float" {action = "toggle";}))
      (bind "SUPER + SHIFT + p" (dsp "window.pin" {action = "toggle";})) # show on every workspace

      # Window groups
      (bind "SUPER + apostrophe" (dsp "group.next" null)) # next tab
      (bind "SUPER + SHIFT + apostrophe" (dsp "group.prev" null)) # previous tab

      # Special workspace
      (bind "SUPER + y" (dsp "workspace.toggle_special" null))
      (bind "SUPER + SHIFT + y" (dsp "window.move" {workspace = "special";}))

      # Exit is deliberately awkward to reach: a finger-slip into logout is unrecoverable.
      (bind "SUPER + CTRL + SHIFT + ALT + delete" (dsp "exit" null))
      (bind "SUPER + SHIFT + r" (exec (lib.getExe reloadScript)))

      # Monitor focus
      (bind "SUPER + comma" (dsp "focus" {monitor = "l";}))
      (bind "SUPER + period" (dsp "focus" {monitor = "r";}))

      # Screenshot binds live in ./screenshots, beside the script they run.
    ]
    ++ map ({
      key,
      workspace,
    }:
      bind "SUPER + ${key}" (dsp "focus" {inherit workspace;}))
    hyprLib.workspaceKeys
    # Move workspace to monitor
    ++ lib.mapAttrsToList (key: monitor: bind "SUPER + CTRL + ${key}" (dsp "workspace.move" {inherit monitor;})) hyprLib.directionKeys;
}
