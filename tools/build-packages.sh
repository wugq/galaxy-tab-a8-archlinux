#!/bin/bash
# Build the packages in packages/ into the pacman repository build/repo.
# usage: build-packages.sh [package...]
set -euo pipefail
top=$(cd "$(dirname "$0")/.." && pwd)

if (($# == 0)); then
  cd "$top/packages"
  set -- *
fi

# Packages record the directory they were built in. Build in /mnt, so that they do not
# tell the builder's home directory.
if [[ -z ${GTA8_IN_NAMESPACE:-} ]]; then
  "$top/tools/make-sysroot.sh" "$@"
  export GTA8_IN_NAMESPACE=1
  # shellcheck disable=SC2016
  exec unshare --map-current-user --keep-caps --mount \
    bash -c \
    'mount --bind "$1" /mnt && shift && exec /mnt/tools/build-packages.sh "$@"' _ "$top" "$@"
fi

mkdir -p "$top"/{dl,build/{makepkg,repo,tmp}}
export SRCDEST=$top/dl BUILDDIR=$top/build/makepkg PKGDEST=$top/build/repo
# /tmp is often in memory and too small for a kernel build
export TMPDIR=$top/build/tmp
export GTA8_FIRMWARE=$top/firmware
# For the packages that link with libraries of the tablet
if [[ $(uname -m) != aarch64 ]]; then
  export GTA8_MESON_CROSS=$top/tools/meson-aarch64.ini
  export GTA8_CMAKE_TOOLCHAIN=$top/tools/cmake-aarch64.cmake
fi
export MAKEFLAGS=${MAKEFLAGS:--j$(nproc)}

for pkg in "$@"; do
  cd "$top/packages/$pkg"
  # -d: the dependencies are aarch64 packages, the host does not have them
  makepkg --config "$top/tools/makepkg-aarch64.conf" -dfC --noconfirm
  mapfile -t files < <(makepkg --config "$top/tools/makepkg-aarch64.conf" --packagelist)
  repo-add -q "$PKGDEST/gta8.db.tar.gz" "${files[@]}"
done
