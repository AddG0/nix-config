# A Safe Eyes guard: a daemon that disables Safe Eyes while a condition holds; the disabled-by-guards sentinel keeps a manual --disable from being undone.
# Known gap: a manual --disable made while a guard is active is still undone when the last guard clears.
{
  lib,
  pkgs,
}: {
  mkGuard = {
    name,
    description,
    conditionFn, # shell defining condition_active(), 0 while Safe Eyes should be off
    eventLoop, # shell that blocks on events (no polling) and calls reconcile
    runtimeInputs ? [],
  }: let
    app = pkgs.writeShellApplication {
      name = "safeeyes-${name}-guard";
      runtimeInputs = with pkgs; [coreutils gnugrep safeeyes] ++ runtimeInputs;
      text = ''
        set -u

        guard_name="${name}-guard"
        state_dir="''${XDG_RUNTIME_DIR:-/tmp}/safeeyes-guards"
        flags_dir="$state_dir/flags"
        sentinel="$state_dir/disabled-by-guards"
        my_flag="$flags_dir/$guard_name"
        mkdir -p "$flags_dir"

        safeeyes_disabled() {
          safeeyes --status 2>/dev/null | grep -qi '^Disabled'
        }

        any_flag() {
          shopt -s nullglob
          local flags=("$flags_dir"/*)
          shopt -u nullglob
          [ "''${#flags[@]}" -gt 0 ]
        }

        # Bound safeeyes IPC so a dying daemon can't wedge us during session
        # teardown. graphical-session.target stops us and safeeyes in parallel;
        # without a timeout, --enable over D-Bus blocks indefinitely.
        safeeyes_cmd() {
          timeout 2 safeeyes "$@" >/dev/null 2>&1 || true
        }

        mark_active() {
          # Note our condition is active. Only initiate --disable (and claim
          # collective ownership via the sentinel) if Safe Eyes is currently
          # ON — otherwise something else (user, other guard) already owns the
          # disabled state and we leave the sentinel alone.
          touch "$my_flag"
          if ! safeeyes_disabled; then
            safeeyes_cmd --disable
            touch "$sentinel"
          fi
        }

        mark_inactive() {
          # Note our condition is no longer active. Re-enable only if no other
          # guard still needs it off AND the sentinel says the guard system
          # was the one that disabled it. If the sentinel is absent, a user
          # disabled Safe Eyes manually and we must not undo that.
          [ ! -e "$my_flag" ] && return 0
          rm -f "$my_flag"
          any_flag && return 0
          if [ -e "$sentinel" ]; then
            rm -f "$sentinel"
            safeeyes_cmd --enable
          fi
        }

        reconcile() {
          if condition_active; then
            mark_active
          else
            mark_inactive
          fi
        }

        # Reconcile once per burst, not once per raw event: an event source can
        # flood us (a camera probed open→closed, a pipewire share's per-object
        # churn) and reconciling per event means a fuser + safeeyes fork-storm.
        # Trailing-edge — after `debounce`s of quiet we reconcile the *settled*
        # state, so a flurry reflects the final condition, not a mid-burst one.
        coalesce_reconcile() {
          local debounce="''${1:-1}" maxwait="''${2:-5}"
          local pending=0 start=0
          while true; do
            if [ "$pending" -eq 0 ]; then
              IFS= read -r _ || break
              pending=1
              start=$SECONDS
            elif IFS= read -r -t "$debounce" _; then
              # A nonstop stream never goes quiet; settle anyway past maxwait.
              if [ "$((SECONDS - start))" -ge "$maxwait" ]; then
                reconcile
                pending=0
              fi
            else
              reconcile
              pending=0
            fi
          done
          # Source closed mid-burst — reconcile the final state before returning.
          if [ "$pending" -eq 1 ]; then reconcile; fi
          return 0
        }

        # On signal, do cleanup and exit — a bare `trap mark_inactive TERM`
        # would run the handler and then resume the event loop, so systemd
        # waits the full TimeoutStopSec before SIGKILL.
        trap mark_inactive EXIT
        trap 'exit 0' INT TERM

        ${conditionFn}

        ${eventLoop}
      '';
    };
  in {
    home.packages = [app];

    systemd.user.services."safeeyes-${name}-guard" = {
      Unit = {
        Description = description;
        After = ["graphical-session.target" "safeeyes.service"];
        Wants = ["safeeyes.service"];
        PartOf = ["graphical-session.target"];
      };

      Service = {
        Type = "simple";
        ExecStart = lib.getExe app;
        Restart = "on-failure";
        RestartSec = 5;
      };

      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
