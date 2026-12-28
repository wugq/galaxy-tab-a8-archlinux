#!/bin/bash
# Build out/{boot,dtbo,rootfs}.img. Needs no root: it runs in a user namespace.
#
# Settings (environment or local.conf):
#   GTA8_DTB        device tree, see packages/device-samsung-gta8/boot.conf
#   GTA8_MIRROR     Arch Linux ARM mirror
#   QEMU_AARCH64    static qemu, if binfmt_misc is not set up on the host
set -euo pipefail
top=$(cd "$(dirname "$0")/.." && pwd)
[[ -r $top/local.conf ]] && . "$top/local.conf"
: "${GTA8_DTB:=ums512-samsung-gta8.dtb}"
: "${GTA8_MIRROR:=http://mirror.archlinuxarm.org/aarch64}"
: "${QEMU_AARCH64:=/usr/bin/qemu-aarch64-static}"
root=$top/build/root
out=$top/out

# Everything below runs as root of a user namespace, with the subordinate IDs of
# /etc/subuid as the other users of the image.
if [[ -z ${GTA8_IN_NAMESPACE:-} ]]; then
  export GTA8_IN_NAMESPACE=1 HOST_HOME=$HOME
  exec unshare --map-auto --map-root-user --mount --pid --fork --kill-child "$0" "$@"
fi

in_root() {
  env -i PATH=/usr/bin HOME=/root LANG=C.UTF-8 chroot "$root" "$@"
}

setup_qemu() {
  [[ $(uname -m) == aarch64 || -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ]] && return
  [[ -x $QEMU_AARCH64 ]] || {
    echo "$QEMU_AARCH64 not found (package qemu-user-static)" >&2
    exit 1
  }
  # binfmt_misc is per user namespace, so this does not touch the host. "F" opens
  # qemu now and lets it work inside the chroot.
  mount -t binfmt_misc none /proc/sys/fs/binfmt_misc
  printf '%s' ":qemu-aarch64:M::\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\xb7\x00:\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:$QEMU_AARCH64:FP" \
    >/proc/sys/fs/binfmt_misc/register
}

fetch() { # file in dl/, sha256, URL
  if [[ ! -e $top/dl/$1 ]]; then
    curl -fL -o "$top/dl/$1.part" "$3"
    mv "$top/dl/$1.part" "$top/dl/$1"
  fi
  echo "$2  $top/dl/$1" | sha256sum -c --quiet
}

setup_keyring() {
  local pkg=archlinuxarm-keyring-20240419-2-any.pkg.tar.xz
  local new=$top/build/gnupg.new
  [[ -d $top/build/gnupg ]] && return
  # The root of trust for all packages, so it is pinned.
  fetch "$pkg" 3cb36869edfe413672a6e932cc55d7f8386e1a9d3b38663cfb3bc6fe0d146e21 \
    "$GTA8_MIRROR/core/$pkg"
  mkdir -p "$top/build/alarm-keyring"
  bsdtar -xf "$top/dl/$pkg" -C "$top/build/alarm-keyring" usr
  rm -rf "$new"
  mkdir -m 755 "$new"
  pacman-key --gpgdir "$new" --init
  pacman-key --gpgdir "$new" \
    --populate-from "$top/build/alarm-keyring/usr/share/pacman/keyrings" \
    --populate archlinuxarm
  gpgconf --homedir "$new" --kill all
  mv "$new" "$top/build/gnupg"
}

mount_root() {
  mkdir -p "$root"
  mount --bind "$root" "$root"
  mkdir -p "$root"/{proc,sys,dev,run,tmp,var/lib/pacman}
  chmod 1777 "$root/tmp"
  mount -t proc proc "$root/proc"
  mount -t tmpfs sys "$root/sys"
  mount -t tmpfs -o mode=755 dev "$root/dev"
  mount -t tmpfs -o mode=755 run "$root/run"
  mount -t tmpfs tmp "$root/tmp"
  local n
  for n in null zero full random urandom tty; do
    touch "$root/dev/$n"
    mount --bind "/dev/$n" "$root/dev/$n"
  done
  ln -s /proc/self/fd "$root/dev/fd"
  ln -s fd/0 "$root/dev/stdin"
  ln -s fd/1 "$root/dev/stdout"
  ln -s fd/2 "$root/dev/stderr"
}

install_packages() {
  local conf=$top/build/pacman.conf
  sed "s|@TOP@|$top|g; s|@ROOT@|$root|g; s|@MIRROR@|$GTA8_MIRROR|g" \
    "$top/tools/pacman.conf" >"$conf"
  # Translations and manuals are a sixth of the image. Later updates skip them too.
  local skip="usr/share/locale/* !usr/share/locale/locale.alias !usr/share/locale/en*"
  skip+=" usr/share/doc/* usr/share/man/* usr/share/info/* usr/share/gtk-doc/*"
  sed -i "s|^\[options\]|&\nNoExtract = $skip|" "$conf"
  # The hooks build the boot image, so its settings have to be there before.
  install -Dm644 "$top/packages/device-samsung-gta8/boot.conf" "$root/etc/samsung-gta8/boot.conf"
  sed -i "s/^DTB=.*/DTB=$GTA8_DTB/" "$root/etc/samsung-gta8/boot.conf"
  mkdir -p "$top/build/pkgcache"
  # Rebuilt local packages keep their version, do not take them from the cache.
  rm -f "$top"/build/pkgcache/*-samsung-gta8*
  mapfile -t packages < <(sed 's/#.*//; /^\s*$/d' "$top/tools/image-packages.txt")
  pacman --config "$conf" --noconfirm --overwrite /etc/samsung-gta8/boot.conf \
    -Sy "${packages[@]}"
  # The next boot.conf is the package's: keep only ours
  rm -f "$root"/etc/samsung-gta8/boot.conf.pac*
  sed -i "s|^#NoExtract.*|NoExtract = $skip|" "$root/etc/pacman.conf"
  grep -q '^NoExtract' "$root/etc/pacman.conf"
}

configure() {
  echo samsung-gta8 >"$root/etc/hostname"
  cat >"$root/etc/fstab" <<'FSTAB'
# x-systemd.growfs: grow the file system to the partition on the first boot
PARTLABEL=userdata  /  ext4  rw,noatime,x-systemd.growfs  0 1
FSTAB
  sed -i 's/^#\(en_US.UTF-8 UTF-8\)/\1/' "$root/etc/locale.gen"
  in_root locale-gen
  echo LANG=en_US.UTF-8 >"$root/etc/locale.conf"
  ln -sf ../usr/share/zoneinfo/UTC "$root/etc/localtime"
  ln -sf ../run/systemd/resolve/stub-resolv.conf "$root/etc/resolv.conf"
  echo '%wheel ALL=(ALL:ALL) ALL' | install -m 440 /dev/stdin "$root/etc/sudoers.d/wheel"

  # Nura's default account. The lock screen of Plasma Mobile is a number pad.
  in_root useradd --create-home --uid 1000 --groups wheel,audio,video,input user
  echo user:147147 | in_root chpasswd
  in_root passwd --lock root

  in_root systemctl preset-all
  # systemd-networkd only has the USB network, which is not a way online.
  in_root systemctl disable systemd-networkd-wait-online.service

  # Made on the tablet: every one needs its own
  : >"$root/etc/machine-id"
  rm -rf "$root/etc/pacman.d/gnupg"
  rm -f "$root"/etc/ssh/ssh_host_* "$root"/var/lib/systemd/random-seed
  rm -rf "$root"/var/cache/pacman/pkg/* "$root"/var/log/pacman.log
}

# The image is for everyone: stop if something of the build host got into it.
check_private() {
  local status=0 keys
  grep -rlF -e "$top" -e "$HOST_HOME/" "$root"/{boot,etc,home,root,usr/lib/modules,var} ||
    status=$?
  # 1: nothing found, 2: files could not be read
  ((status == 1)) || {
    echo "the files above contain paths of the build host, or the check failed" >&2
    exit 1
  }
  keys=$(find "$root"/{etc,home,root} -name authorized_keys -o -name 'ssh_host_*' \
    -o -name private-keys-v1.d)
  [[ -z $keys ]] || {
    echo "the image contains keys: $keys" >&2
    exit 1
  }
}

make_images() {
  mkdir -p "$out"
  # Without the list, an interrupted build does not look complete
  rm -f "$out/SHA256SUMS"
  install -m 644 "$root/boot/boot.img" "$out/boot.img"

  # LK merges Samsung's overlay for this board from dtbo into our device tree.
  # An empty one with the same ID takes its place.
  dtc -q -I dts -O dtb -o "$top/build/dtbo-noop.dtb" "$top/dl/dtbo-noop.dts"
  mkdtboimg create "$out/dtbo.img" --page_size=2048 "$top/build/dtbo-noop.dtb" --id=0x1100
  avbtool add_hash_footer --image "$out/dtbo.img" --partition_name dtbo \
    --partition_size $((8 << 20)) --algorithm NONE

  umount -R "$root"/{proc,sys,dev,run,tmp}
  local size
  size=$(($(du -sm --apparent-size "$root" | cut -f1) * 115 / 100 + 300))
  rm -f "$out"/rootfs.raw
  mkfs.ext4 -q -L gta8-arch -d "$root" "$out/rootfs.raw" "${size}M"
  img2simg "$out/rootfs.raw" "$out/rootfs.img"
  rm "$out/rootfs.raw"
  # Heimdall cuts larger files off
  (($(stat -c %s "$out/rootfs.img") < 4 << 30)) || {
    echo "rootfs.img is larger than 4 GiB" >&2
    exit 1
  }
  (cd "$out" && sha256sum boot.img dtbo.img rootfs.img >SHA256SUMS)
  ls -l "$out"
}

mkdir -p "$top"/{build,dl}
setup_qemu
setup_keyring
fetch dtbo-noop.dts 533cb2ebe62737728bd5ae53f78256cab1e3f65bfc681e18b6cd7916a2e1a666 \
  https://raw.githubusercontent.com/librehat/gta8-sm-x200-linux/7703f863a5a9446dbdf0a2ae93979ea4a0ffbc3c/tools/dtbo-noop.dts
rm -rf --one-file-system "$root"
mount_root
install_packages
configure
check_private
make_images
