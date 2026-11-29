# The pre-bwrap snippet walking a fake /proc from Steam up to its gamescope; ./pre-bwrap.bats.
{
  harness,
  pkgs,
  ...
}: let
  menus = import ../. {
    inherit pkgs;
    procRoot = ''"$FAKE_PROC"'';
  };

  # Starts as a Steam whose ancestors, nearest first, are "comm|arg arg…"; prints what Steam would inherit.
  steamUnder = pkgs.writeShellScript "steam-under" ''
    entry() {
      mkdir -p "$FAKE_PROC/$1"
      printf '%s\n' "$2" >"$FAKE_PROC/$1/comm"
      printf '%s (%s) S %s 0 0\n' "$1" "$2" "$3" >"$FAKE_PROC/$1/stat"
      read -ra words <<<"$4"
      printf '%s\0' "''${words[@]}" >"$FAKE_PROC/$1/cmdline"
    }
    pid=1000
    entry $$ steam-bwrap "$pid" steam
    for ancestor in "$@"; do
      if [[ $ancestor == "''${*: -1}" ]]; then parent=1; else parent=$((pid + 1)); fi
      entry "$pid" "''${ancestor%%|*}" "$parent" "''${ancestor#*|}"
      pid=$parent
    done
    ${menus.preBwrapCmds}
    printf 'LD_PRELOAD=%s\nEGPU_TFP=%s\n' "''${LD_PRELOAD:-}" "''${EGPU_TFP:-}"
  '';
in
  harness.bats "nvidia-steam-menus" [./pre-bwrap.bats] {
    inherit steamUnder;
    menuFix = "${menus.library}/lib/libegpu-steam-ui.so";
  }
