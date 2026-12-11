# shellcheck shell=bash
# Adds driver folders to openvrpaths.vrpath's external_drivers, as `vrpathreg adddriver` would, and drops ones in the managed folder whose link is gone.
# Usage: register-driver.sh <openvrpaths.vrpath> <managed folder> [<driver folder> ...]
registry=$1
managed=$2
shift 2

if [ ! -f "$registry" ]; then
  if [ $# -gt 0 ]; then
    echo "steamvr-driver: $registry does not exist yet (SteamVR writes it on first run); nothing registered"
  fi
  exit 0
fi
if [ ! -s "$registry" ] || ! registered=$(jq -r '(.external_drivers // [])[]' "$registry"); then
  echo "steamvr-driver: could not parse $registry; left unchanged" >&2
  exit 1
fi

stale=()
while IFS= read -r entry; do
  if [[ $entry == "$managed"/* && ! -e $entry ]]; then stale+=("$entry"); fi
done <<<"$registered"

# A JSON array of the arguments.
json_list() { printf '%s\n' "$@" | jq -R . | jq -s 'map(select(. != ""))'; }

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
# shellcheck disable=SC2016 # $stale and $declared are jq variables
jq --argjson stale "$(json_list "${stale[@]}")" --argjson declared "$(json_list "$@")" \
  '.external_drivers = ((.external_drivers // []) - $stale | . + ($declared - .))' \
  "$registry" >"$tmp"
for entry in "${stale[@]}"; do echo "steamvr-driver: dropped $entry, whose driver Nix no longer links"; done
# Keeps SteamVR's own formatting when nothing changes.
if ! jq -e --slurpfile new "$tmp" '. == $new[0]' "$registry" >/dev/null; then
  cat "$tmp" >"$registry"
fi
