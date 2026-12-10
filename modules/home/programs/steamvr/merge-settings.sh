# Merges declared SteamVR settings into steamvr.vrsettings, and deletes the ones a previous run declared that no longer are.
# Usage: merge-settings.sh <steamvr.vrsettings> <declared.json> <state.json>
settings=$1
declared=$2
state=$3

if [ ! -f "$settings" ]; then
  echo "steamvr-settings: $settings does not exist yet (SteamVR writes it on first run); nothing merged"
  exit 0
fi

previous='{}'
[ ! -f "$state" ] || previous=$(cat "$state")

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

# Leaf paths stop at non-objects, so an array setting is replaced or removed whole.
if ! jq --slurpfile declared "$declared" --argjson previous "$previous" '
  def leafpaths: if type == "object" and length > 0 then to_entries[] | [.key] + (.value | leafpaths) else [] end;
  ($declared[0] | [leafpaths | select(length > 0)]) as $keep
  | [$previous | leafpaths | select(length > 0) | select(. as $p | $keep | any(. == $p) | not)] as $stale
  | delpaths($stale)
  | reduce ($stale[] | . as $p | range(length - 1; 0; -1) | $p[:.]) as $parent (.;
      if getpath($parent) == {} then delpaths([$parent]) else . end)
  | . * $declared[0]
' "$settings" >"$tmp"; then
  echo "steamvr-settings: could not parse $settings or the declared settings; left unchanged" >&2
  exit 1
fi

if ! cmp -s "$tmp" "$settings"; then
  cat "$tmp" >"$settings"
fi
mkdir -p "$(dirname "$state")"
cp "$declared" "$state"
