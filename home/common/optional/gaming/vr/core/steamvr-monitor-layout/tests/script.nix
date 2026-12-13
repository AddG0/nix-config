# Runs the REAL steamvr-monitor-layout from ../layout.nix with each backend against stand-ins for pgrep, hyprctl and niri. The cases are in ./hyprland.bats and ./niri.bats.
{
  pkgs,
  lib,
  harness,
  ...
}: let
  # A process counts as running while its name is a line of $RUNNING.
  procps = pkgs.writeShellScriptBin "pgrep" ''
    [ "$1" = -x ] || exit 2
    grep -qx -- "$2" "$RUNNING"
  '';

  # Each backend's held file: the fragment Hyprland sources, non-empty while held, and niri's marker.
  hyprlandHeld = "$XDG_RUNTIME_DIR/steamvr-monitor-layout.conf";
  niriHeld = "$XDG_RUNTIME_DIR/steamvr-monitor-layout.held";

  # Records a command in $COMMANDS, and in $HELD_COMMANDS too while `held` (a test expression) holds.
  record = held: ''
    echo "$*" >>"$COMMANDS"
    if ${held}; then echo "$*" >>"$HELD_COMMANDS"; fi
  '';

  # Replies $HYPRCTL_REPLY, or ok.
  hyprctl = pkgs.writeShellScriptBin "hyprctl" ''
    ${record ''[ -s "${hyprlandHeld}" ]''}
    echo "''${HYPRCTL_REPLY:-ok}"
  '';

  # Lists $NIRI_OUTPUTS; records `output …` requests and replies $NIRI_REPLY, or "Applied".
  niri = pkgs.writeShellScriptBin "niri" ''
    [ "$1 $2" = "msg --json" ] || exit 2
    shift 2
    case $1 in
      outputs) cat "$NIRI_OUTPUTS" ;;
      output)
        ${record ''[ -e "${niriHeld}" ]''}
        echo "''${NIRI_REPLY:-\"Applied\"}"
        ;;
      *) exit 2 ;;
    esac
  '';

  layout = backend: compositor: held:
    lib.getExe (pkgs.callPackage ../layout.nix {
      inherit backend compositor held procps;
    });
in
  harness.bats "steamvr-monitor-layout-test" [./hyprland.bats ./niri.bats] {
    nativeBuildInputs = [pkgs.coreutils pkgs.jq];
    # Each .bats file reaches the store alone, so a relative load would miss it.
    common = "${./_common.bash}";
    hyprland_layout = layout ../hyprland.sh hyprctl hyprlandHeld;
    niri_layout = layout ../niri.sh niri niriHeld;
  }
