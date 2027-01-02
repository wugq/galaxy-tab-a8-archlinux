#!/bin/bash
# Functions for packages from Arch Linux ARM, for the other scripts here. They set $top.
# shellcheck disable=SC2154
# local.conf is optional and not in the repository.
# shellcheck source=/dev/null
[[ -r $top/local.conf ]] && . "$top/local.conf"
: "${GTA8_MIRROR:=http://mirror.archlinuxarm.org/aarch64}"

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

pacman_conf() { # root directory
  sed "s|@TOP@|$top|g; s|@ROOT@|$1|g; s|@MIRROR@|$GTA8_MIRROR|g" "$top/tools/pacman.conf"
}
