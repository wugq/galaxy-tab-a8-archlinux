#!/bin/bash
# Take the files firmware-samsung-gta8 needs out of Samsung's firmware package.
# usage: extract-firmware.sh AP_X200....tar.md5 BL_X200....tar.md5
# Needs about 15 GB in build/ while it runs.
set -euo pipefail
ap=$(realpath "$1")
bl=$(realpath "$2")
top=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$top/build"
tmp=$(mktemp -d "$top/build/firmware.XXXX")
trap 'rm -rf "$tmp"' EXIT
out=$tmp/firmware
mkdir -p "$out"/{uwe5622,touchscreen,audio,gnss}

# The firmware of the Wi-Fi, Bluetooth and GNSS chip and of the PMSYS coprocessor have
# partitions of their own, all other files are in "vendor", a logical partition in "super".
cd "$tmp"
tar -xf "$ap" --wildcards 'super.img*' '*EXEC_KERNEL_IMAGE.bin*' 'gnssmodem.bin*'
tar -xf "$bl" --wildcards 'sharkl5pro_cm4.bin*'
for f in *.lz4; do
  [[ -e $f ]] && lz4 -dq --rm "$f"
done
mv EXEC_KERNEL_IMAGE.bin "$out/uwe5622/wcnmodem.bin"
mv gnssmodem.bin "$out/gnss/gnssmodem.bin"
mv sharkl5pro_cm4.bin "$out/gnss/pm_sys.bin"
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
  copy "$dir" 'EXEC_CALIBRATE_qmc6308' gnss
done

# debugfs reports success for files it could not read. The tablets differ in the
# touchscreen, so all three kinds have to be there.
for file in uwe5622/{wcnmodem.bin,wifi_board_config.ini,'bt_configure_*.ini'} \
  touchscreen/{'nt36523b*.bin','hx83102e*.bin','focaltech_ts_fw_*.bin'} \
  'audio/aw882xx_pid_*_acf.bin' \
  gnss/{gnssmodem.bin,pm_sys.bin,EXEC_CALIBRATE_qmc6308}; do
  compgen -G "$out/$file" >/dev/null || {
    echo "$file is not in the firmware package" >&2
    exit 1
  }
done
empty=$(find "$out" -type f -empty)
[[ -z $empty ]] || {
  echo "could not be read: $empty" >&2
  exit 1
}

# Files of another release must not stay
for dir in "$out"/*/; do
  dir=$(basename "$dir")
  rm -rf "$top/firmware/$dir"
  mv "$out/$dir" "$top/firmware/"
done
