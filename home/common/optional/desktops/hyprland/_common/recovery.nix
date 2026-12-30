# After Hyprland boots into its recovery config, rerun what `hyprctl reload` skips; invoked from extraConfig to avoid recursing on settings.workspace.
{
  config,
  pkgs,
  lib,
  ...
}: let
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

  # exec-once dispatched against the recovery config, so the real entries never fire on their own.
  execOnceRelaunch = pkgs.writeShellScript "hyprland-recovery-exec-once" ''
    set -eu
    config="''${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.conf"
    [ -r "$config" ] || exit 0
    ${pkgs.gnused}/bin/sed -n 's/^[[:space:]]*exec-once[[:space:]]*=[[:space:]]*//p' "$config" \
      | while IFS= read -r line; do
          [ -n "$line" ] || continue
          setsid sh -c "$line" >/dev/null 2>&1 &
        done
  '';

  # Workspace monitor rules bind only at creation, so ones made during recovery sit on the wrong output.
  trim = s: lib.removePrefix " " (lib.removeSuffix " " s);
  parsePin = wsString: let
    parts = lib.splitString "," wsString;
    workspace = trim (builtins.head parts);
    monitorPart =
      lib.findFirst
      (p: lib.hasPrefix "monitor:" (trim p))
      null
      (builtins.tail parts);
  in
    if monitorPart == null
    then null
    else {
      inherit workspace;
      monitor = lib.removePrefix "monitor:" (trim monitorPart);
    };
  workspaces = config.wayland.windowManager.hyprland.settings.workspace or [];
  pins = lib.filter (x: x != null) (map parsePin workspaces);
  workspaceRepin = pkgs.writeShellScript "hyprland-recovery-workspaces" ''
    set -eu
    ${lib.concatMapStringsSep "\n"
      (p: "${hyprctl} dispatch moveworkspacetomonitor ${p.workspace} ${p.monitor}")
      pins}
  '';

  # Runs once per instance (marker keyed on $HYPRLAND_INSTANCE_SIGNATURE), only if its log shows recoverycfg.conf.
  recoveryHandler = pkgs.writeShellScript "hyprland-recovery-handler" ''
    set -eu
    runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    sig="''${HYPRLAND_INSTANCE_SIGNATURE:-unknown}"
    marker="$runtime_dir/hyprland-recovery-handled-$sig"
    log="$runtime_dir/hypr/$sig/hyprland.log"
    [ -e "$marker" ] && exit 0
    [ -r "$log" ] || exit 0
    ${pkgs.gnugrep}/bin/grep -qF "recoverycfg.conf" "$log" || exit 0
    # GC orphan markers from dead Hyprland instances before planting ours.
    for m in "$runtime_dir"/hyprland-recovery-handled-*; do
      [ -e "$m" ] || continue
      osig="''${m##*-handled-}"
      [ -d "$runtime_dir/hypr/$osig" ] || rm -f "$m"
    done
    ${serviceRelaunch} || true
    ${execOnceRelaunch} || true
    ${workspaceRepin} || true
    touch "$marker"
  '';
in {
  wayland.windowManager.hyprland.extraConfig = lib.mkAfter ''
    exec = ${recoveryHandler}
  '';
}
