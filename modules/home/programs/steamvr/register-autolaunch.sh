# shellcheck shell=bash
# Registers SteamVR app manifests with auto-launch on, as an app's OpenVR install call would, and drops ones in the managed folder whose file is gone.
# Usage: register-autolaunch.sh <Steam config dir> <managed folder> [<managed folder>/<app key>.vrmanifest ...]
config=$1
managed=$2
shift 2

appconfig=$config/appconfig.json
if [ ! -f "$appconfig" ]; then
  if [ $# -gt 0 ]; then
    echo "steamvr-autolaunch: $appconfig does not exist yet (SteamVR writes it on first run); nothing registered"
  fi
  exit 0
fi

# Writes jq's output over $1 only when the JSON changes, so SteamVR's own formatting survives a no-op run.
update() {
  local file=$1 tmp
  shift
  tmp=$(mktemp)
  # An empty file is no input to jq, which then prints nothing and succeeds.
  if [ ! -s "$file" ] || ! jq "$@" "$file" >"$tmp"; then
    rm -f "$tmp"
    echo "steamvr-autolaunch: could not parse $file; left unchanged" >&2
    return 1
  fi
  if ! jq -e --slurpfile new "$tmp" '. == $new[0]' "$file" >/dev/null; then
    cat "$tmp" >"$file"
  fi
  rm -f "$tmp"
}

# A JSON array of the arguments.
json_list() { printf '%s\n' "$@" | jq -R . | jq -s 'map(select(. != ""))'; }

if [ ! -s "$appconfig" ] || ! registered=$(jq -r '(.manifest_paths // [])[]' "$appconfig"); then
  echo "steamvr-autolaunch: could not parse $appconfig; left unchanged" >&2
  exit 1
fi
stale=()
while IFS= read -r entry; do
  if [[ $entry == "$managed"/* && ! -e $entry ]]; then stale+=("$entry"); fi
done <<<"$registered"

# shellcheck disable=SC2016 # $stale and $declared are jq variables
update "$appconfig" --argjson stale "$(json_list "${stale[@]}")" --argjson declared "$(json_list "$@")" \
  '.manifest_paths = ((.manifest_paths // []) - $stale | . + ($declared - .))'

# A manifest is named for its app key, which also names its auto-launch setting.
for entry in "${stale[@]}"; do
  rm -f "$config/vrappconfig/$(basename "$entry" .vrmanifest).vrappconfig"
  echo "steamvr-autolaunch: dropped $entry, whose manifest Nix no longer links"
done
for manifest in "$@"; do
  appsettings=$config/vrappconfig/$(basename "$manifest" .vrmanifest).vrappconfig
  if [ ! -f "$appsettings" ]; then
    mkdir -p "$(dirname "$appsettings")"
    echo '{}' >"$appsettings"
  fi
  update "$appsettings" '.autolaunch = true'
done
