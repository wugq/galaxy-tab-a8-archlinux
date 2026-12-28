#!/bin/bash
# Take the files firmware-samsung-gta8 needs out of Samsung's firmware package.
# usage: extract-firmware.sh AP_X200....tar.md5
# Needs about 15 GB in build/ while it runs.
set -euo pipefail
ap=$(realpath "$1")
top=$(cd "$(dirname "$0")/.." && pwd)
out=$top/firmware
mkdir -p "$top/build" "$out"/{uwe5622,touchscreen,audio}
tmp=$(mktemp -d "$top/build/firmware.XXXX")
trap 'rm -rf "$tmp"' EXIT

# The modem image of the Wi-Fi and Bluetooth chip has a partition of its own, all other
# files are in "vendor", a logical partition in "super".
cd "$tmp"
tar -xf "$ap" --wildcards 'super.img*' '*EXEC_KERNEL_IMAGE.bin*'
for f in *.lz4; do
  [[ -e $f ]] && lz4 -dq --rm "$f"
done
mv EXEC_KERNEL_IMAGE.bin "$out/uwe5622/wcnmodem.bin"
if [[ $(od -An -tx4 -N4 super.img) == *ed26ff3a ]]; then
  simg2img super.img super.raw
  mv super.raw super.img
fi
lpunpack -p vendor super.img .

copy() { # directory in vendor, name pattern, directory in firmware/
  local name
  while read -r name; do
    # shellcheck disable=SC2053
    [[ $name == $2 ]] || continue
    debugfs -R "dump $1/$name $out/$3/$name" vendor.img 2>/dev/null
    echo "$3/$name"
  done < <(debugfs -R "ls -p $1" vendor.img 2>/dev/null | cut -d/ -f6)
}
for dir in /etc /etc/{wifi,bluetooth,firmware} /firmware /firmware/tsp_novatek; do
  copy "$dir" 'wifi_board_config.ini' uwe5622
  copy "$dir" 'bt_configure_*.ini' uwe5622
  copy "$dir" 'nt36523b*.bin' touchscreen
  copy "$dir" 'hx83102e*.bin' touchscreen
  copy "$dir" 'focaltech_ts_fw_*.bin' touchscreen
  copy "$dir" 'aw882xx_pid_*_acf.bin' audio
done
