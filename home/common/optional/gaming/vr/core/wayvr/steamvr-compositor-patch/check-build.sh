# shellcheck shell=bash
# Prints a notice when the vrcompositor given as $1 is neither build the patch knows; silent otherwise. Hashes are prepended by ./default.nix.
: "${unpatched_sha256:?}" "${patched_sha256:?}"
file=$1

[ -e "$file" ] || exit 0
sum=$(sha256sum "$file" | cut -d' ' -f1)
case $sum in
"$unpatched_sha256" | "$patched_sha256") ;;
*)
  echo "SteamVR's vrcompositor is no longer the 2.19.6 build steamvr-compositor-patch targets (sha256 $sum)."
  echo "If SteamVR-for-Linux#1078 is fixed, remove home/common/optional/gaming/vr/core/wayvr/steamvr-compositor-patch; otherwise update its offset and hashes for this build."
  ;;
esac
