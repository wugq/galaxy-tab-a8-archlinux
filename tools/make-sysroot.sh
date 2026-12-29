#!/bin/bash
# Unpack the aarch64 libraries and headers that packages need into build/sysroot.
# usage: make-sysroot.sh package...
#
# build-packages.sh runs it. Only aarch64 packages with makedepends need it. A new sysroot
# each time keeps libraries out that no package names. Nothing in it runs.
set -euo pipefail
top=$(cd "$(dirname "$0")/.." && pwd)
root=$top/build/sysroot
conf=$top/build/pacman-sysroot.conf

if [[ -z ${GTA8_IN_NAMESPACE:-} ]]; then
  [[ $(uname -m) != aarch64 ]] || exit 0
  export GTA8_FIRMWARE=$top/firmware
  names=()
  for pkg in "$@"; do
    cd "$top/packages/$pkg"
    # Up to the first pkgname: what a split package adds later is for the installed package
    info=$(makepkg --config "$top/tools/makepkg-aarch64.conf" --printsrcinfo |
      sed '/^pkgname = /,$d')
    [[ $info == *$'\tarch = aarch64'* && $info == *$'\tmakedepends = '* ]] || continue
    mapfile -t -O "${#names[@]}" names < <(sed -nE 's/^\t(make)?depends = //p' <<<"$info")
  done
  ((${#names[@]})) || exit 0
  mkdir -p "$top"/{build,dl}
  # As in build-image.sh: files of other users need the subordinate IDs
  export GTA8_IN_NAMESPACE=1
  exec unshare --map-auto --map-root-user --mount --pid --fork --kill-child \
    "$top/tools/make-sysroot.sh" "${names[@]}"
fi

# shellcheck source=tools/alarm.sh
. "$top/tools/alarm.sh"
setup_keyring
rm -rf --one-file-system "$root"
mkdir -p "$root/var/lib/pacman" "$top/build/pkgcache"
# Without our own packages. The hooks and ldconfig would need qemu.
skip="usr/share/libalpm/hooks/* etc/ld.so.conf"
skip+=" usr/share/locale/* usr/share/doc/* usr/share/man/* usr/share/info/* usr/share/gtk-doc/*"
pacman_conf "$root" | sed "/^\[gta8\]/,/^$/d; s|^\[options\]|&\nNoExtract = $skip|" >"$conf"
pacman --config "$conf" --noconfirm --noscriptlet -Sy "$@"
# The cross compiler of Arch Linux looks here
ln -s usr/include "$root/include"
