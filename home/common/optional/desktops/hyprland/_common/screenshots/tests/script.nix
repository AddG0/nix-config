# Runs the screenshot script's REAL monitor-under-cursor.jq over fixture hyprctl batch replies, and the REAL script against its single-instance lock.
{
  pkgs,
  harness,
  ...
}: let
  colors = {
    base00 = "1e1e2e";
    base0D = "89b4fa";
  };

  # Answers queries with one monitor and logs each eval to $EVALS, replying $EVAL_REPLY or ok; like the real one it exits 7 on an error reply.
  hyprctl = pkgs.writeShellScriptBin "hyprctl" ''
    case "$1" in
      --batch) echo '{"x": 1, "y": 1} [{"name": "DP-3", "x": 0, "y": 0, "width": 3840, "height": 2160, "scale": 1, "transform": 0, "focused": true}]' ;;
      eval)
        echo "$2" >>"$EVALS"
        echo "''${EVAL_REPLY:-ok}"
        case "''${EVAL_REPLY:-ok}" in error:*) exit 7 ;; esac
        ;;
      *) exit 2 ;;
    esac
  '';
  failingGrim = pkgs.writeShellScriptBin "grim" ''
    touch "$GRIM_RAN"
    exit 1
  '';
  # Prints the script's stderr instead of sending it to the journal, so `run` captures it.
  systemdCat = pkgs.writeShellScriptBin "systemd-cat" "exec cat";
in
  harness.bats "screenshots-test" [./monitor-under-cursor.bats ./single-instance.bats ./look.bats] {
    nativeBuildInputs = [pkgs.jq pkgs.util-linux];
    monitorUnderCursor = ../monitor-under-cursor.jq;
    screenshot = pkgs.lib.getExe (import ../screenshot.nix {
      inherit pkgs colors;
    });
    failingScreenshot = pkgs.lib.getExe (import ../screenshot.nix {
      pkgs =
        pkgs
        // {
          hyprland = hyprctl;
          grim = failingGrim;
          systemd = systemdCat;
        };
      inherit colors;
    });
  }
