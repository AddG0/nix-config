# Keeps output@<monitor>.target active for each monitor Hyprland shows, and game-on-output@<monitor>.target while a `game` window sits on that monitor's visible workspace.
socket="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"

# sync <template> [name...]: starts the template's instances for the names given and stops every other active one.
sync() {
  local template=$1 active unit name
  shift
  local -A wanted=()
  for name in "$@"; do wanted[$name]=1; done

  if ! active=$(systemctl --user list-units --plain --no-legend --state=active "$template@*.target"); then
    echo "listing active $template@ targets failed; leaving them as they are" >&2
    return
  fi
  while read -r unit _; do
    [ -n "$unit" ] || continue
    name=${unit#"$template@"}
    name=${name%.target}
    if [ -n "${wanted[$name]:-}" ]; then
      unset "wanted[$name]"
    elif ! systemctl --user stop "$unit"; then
      echo "stopping $unit failed" >&2
    fi
  done <<<"$active"
  for name in "${!wanted[@]}"; do
    if ! systemctl --user start "$template@$name.target"; then
      echo "starting $template@$name.target failed" >&2
    fi
  done
}

reconcile() {
  local monitors clients outputs games
  if ! monitors=$(hyprctl -j monitors) || ! clients=$(hyprctl -j clients); then
    echo "querying Hyprland's monitors and clients failed; leaving the targets as they are" >&2
    return
  fi
  # `game` is the tag gaming's window rules give game windows; rule-applied tags carry a `*` suffix.
  if ! outputs=$(jq -r '.[] | select(.disabled | not) | .name' <<<"$monitors") ||
    ! games=$(jq -rn --argjson m "$monitors" --argjson c "$clients" '
      $m[] | select(.disabled | not) | . as $mon
      | select(any($c[]; .monitor == $mon.id and .workspace.id == $mon.activeWorkspace.id
                         and (.tags | any(rtrimstr("*") == "game"))))
      | .name'); then
    echo "reading Hyprland's monitors and clients failed; leaving the targets as they are" >&2
    return
  fi
  # shellcheck disable=SC2086 # one monitor name per word
  sync output $outputs
  # shellcheck disable=SC2086
  sync game-on-output $games
}

reconcile
# Filtered before the drain, so a window retitling itself many times a second can't hold a reconcile off.
while IFS= read -r _; do
  # Drain the burst one action produces, then reconcile once on the settled state.
  while IFS= read -r -t 0.2 _; do :; done
  reconcile
done < <(socat -u UNIX-CONNECT:"$socket" - |
  grep --line-buffered -E '^(openwindow|closewindow|movewindowv2|workspacev2|monitoradded|monitorremoved|configreloaded)>>')

echo "Hyprland event socket $socket closed" >&2
exit 1
