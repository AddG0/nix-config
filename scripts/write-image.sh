#!/usr/bin/env bash
# Writes a disk image (an installer .iso or a zstd-compressed SD .img.zst) to a USB drive, asking which one when none is given.
set -euo pipefail

# shellcheck disable=SC1091
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

image=${1:-}
drive=${2:-}
if [[ ! -f $image ]]; then
  red "No image at '${image:-<none>}'; build one first."
  exit 1
fi

if [[ -z $drive ]]; then
  drives=()
  mapfile -t drives < <(lsblk -dpno NAME,SIZE,MODEL,TRAN | awk '$NF == "usb"')
  if [[ ${#drives[@]} -eq 0 ]]; then
    red "No USB drives found; plug the drive in or pass it."
    exit 1
  fi
  blue "USB drives:"
  choice=""
  select choice in "${drives[@]}"; do
    [[ -n $choice ]] && break
  done
  if [[ -z $choice ]]; then
    red "No drive chosen."
    exit 1
  fi
  drive=${choice%% *}
fi

if ! transport=$(lsblk -dno TRAN "$drive" 2>/dev/null); then
  red "$drive is not a block device."
  exit 1
fi
# Checked for a drive passed by hand too, so an internal disk is never a target.
if [[ $transport != usb ]]; then
  red "$drive is not a USB drive ($(lsblk -dno TRAN,MODEL "$drive" | xargs)); refusing to overwrite it."
  exit 1
fi
# Card readers report 0 bytes with no card, and some never notice one inserted later.
if [[ $(lsblk -dbno SIZE "$drive") -eq 0 ]]; then
  red "$drive has no media; with a card reader, replug it with the card already in."
  exit 1
fi
if lsblk -no MOUNTPOINTS "$drive" | grep -q .; then
  red "$drive has mounted partitions; unmount them first:"
  lsblk -o NAME,SIZE,MOUNTPOINTS "$drive" >&2
  exit 1
fi

lsblk -o NAME,SIZE,MODEL,TRAN "$drive"
if ! no_or_yes "Overwrite everything on $drive with $image?"; then
  red "Nothing was written."
  exit 1
fi
case $image in
*.zst) zstd -dc "$image" | sudo dd of="$drive" bs=4M status=progress oflag=sync ;;
*) sudo dd if="$image" of="$drive" bs=4M status=progress oflag=sync ;;
esac
