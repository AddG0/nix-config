# shellcheck shell=bash
# Patches the vrcompositor given as $1 when it is the known unpatched build, and leaves any other build alone; the build's hashes, offset and byte are prepended by ./default.nix.
: "${unpatched_sha256:?}" "${patched_sha256:?}" "${offset:?}" "${patched_byte:?}"
file=$1
log() { echo "steamvr-compositor-patch: $*"; }

if [ ! -e "$file" ]; then
  log "$file does not exist; SteamVR is not installed, nothing to patch"
  exit 0
fi

# Steam rewrites the file in place during an update; hash it only once it has sat unchanged for 5 seconds.
while [ $(($(date +%s) - $(stat -c %Y "$file"))) -lt 5 ]; do sleep 1; done

inode=$(stat -c %i "$file")
sum=$(sha256sum "$file" | cut -d' ' -f1)
case $sum in
"$patched_sha256")
  log "$file is already patched"
  exit 0
  ;;
"$unpatched_sha256") ;;
*)
  log "$file is an unknown build (sha256 $sum), patch skipped: SteamVR-for-Linux#1078 may be fixed, or this build needs a new offset"
  exit 0
  ;;
esac

# A sibling temp file renamed over the original: the running compositor keeps its inode, and the swap is atomic.
tmp=$(mktemp "$file.patch.XXXXXX")
trap 'rm -f "$tmp"' EXIT
cp --preserve=mode,timestamps "$file" "$tmp"
printf %b "\\x$patched_byte" | dd of="$tmp" bs=1 seek=$((offset)) conv=notrunc status=none

got=$(sha256sum "$tmp" | cut -d' ' -f1)
if [ "$got" != "$patched_sha256" ]; then
  log "writing byte $patched_byte at offset $offset of $file gave sha256 $got, expected $patched_sha256; $file left unpatched" >&2
  exit 1
fi

if [ "$(stat -c %i "$file")" != "$inode" ]; then
  log "$file was replaced while it was being patched; left alone for the run its change triggers"
  exit 0
fi
mv -f "$tmp" "$file"
log "patched $file (byte $patched_byte at offset $offset, SteamVR-for-Linux#1078); restart SteamVR if it is running"
