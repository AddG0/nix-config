# After Hyprland boots into its recovery config, rerun what `hyprctl reload` skips; hooked in from extraConfig since it reads `settings`.
{
  config,
  pkgs,
  lib,
  ...
}: let
  hypr = lib.custom.hyprland;
  hyprLib = import ./lib.nix {inherit lib;};
  inherit (config.wayland.windowManager.hyprland) settings;
  hyprctl = "${pkgs.hyprland}/bin/hyprctl";
  systemctl = "${pkgs.systemd}/bin/systemctl";

  # Restart user services that died with the previous compositor; `start --no-block` skips active ones.
  serviceRelaunch = pkgs.writeShellScript "hyprland-recovery-services" ''
    set -eu
    for target in graphical-session.target xdg-desktop-autostart.target; do
      ${systemctl} --user show "$target" -p Wants --value 2>/dev/null \
        | tr ' ' '\n' \
        | while IFS= read -r unit; do
            [ -n "$unit" ] || continue
            ${systemctl} --user reset-failed "$unit" 2>/dev/null || true
            ${systemctl} --user start --no-block "$unit" 2>/dev/null || true
          done
    done
  '';

  # hyprland.start fires against the recovery config, so our own start handlers never run on their own.
  startHandlers = lib.filter (entry: lib.head entry._args == "hyprland.start") (settings.on or []);
  startRelaunch = pkgs.writeShellScript "hyprland-recovery-start" ''
    set -eu
    ${lib.concatMapStringsSep "\n" (entry: "${hyprctl} eval ${lib.escapeShellArg "(${(lib.last entry._args).expr})()"}") startHandlers}
  '';

  # Workspace monitor rules bind only at creation, so ones made during recovery sit on the wrong output.
  workspaceRepin = pkgs.writeShellScript "hyprland-recovery-workspaces" ''
    set -eu
    ${lib.concatMapStringsSep "\n"
      (pin: "${hyprctl} dispatch ${lib.escapeShellArg (hypr.dsp "workspace.move" (lib.getAttrs ["workspace" "monitor"] pin)).expr}")
      (hyprLib.pinnedWorkspaces settings)}
  '';

  # Runs once per instance (marker keyed on $HYPRLAND_INSTANCE_SIGNATURE), only if Hyprland wrote it a recovery config.
  recoveryHandler = pkgs.writeShellScript "hyprland-recovery-handler" ''
    set -eu
    runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    sig="''${HYPRLAND_INSTANCE_SIGNATURE:-unknown}"
    marker="$runtime_dir/hyprland-recovery-handled-$sig"
    [ -e "$marker" ] && exit 0
    [ -e "$runtime_dir/hypr/$sig/recoverycfg.lua" ] || exit 0
    # GC orphan markers from dead Hyprland instances before planting ours.
    for m in "$runtime_dir"/hyprland-recovery-handled-*; do
      [ -e "$m" ] || continue
      osig="''${m##*-handled-}"
      [ -d "$runtime_dir/hypr/$osig" ] || rm -f "$m"
    done
    ${serviceRelaunch} || true
    ${startRelaunch} || true
    ${workspaceRepin} || true
    touch "$marker"
  '';
in {
  wayland.windowManager.hyprland.extraConfig = lib.mkAfter ''
    hl.on("config.reloaded", function() hl.exec_cmd("${recoveryHandler}") end)
  '';
}
