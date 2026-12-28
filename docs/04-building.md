# Chapter 4. Building

## 4.1. Synopsis

This chapter describes the build computer and how to change the image.
The build itself is part of [Installing](02-installing.md#23-building-the-images).

Read this chapter to learn:

- Which packages the computer needs.
- Which settings the build has.
- How to change the image.

## 4.2. Requirements

- A computer with Arch Linux, x86-64 or aarch64, and 30 GB of free space.
- A normal user account with a range in `/etc/subuid` and `/etc/subgid`.

Install the tools:

```
# pacman -S --needed base-devel aarch64-linux-gnu-gcc android-tools bc cpio dtc e2fsprogs git lz4 python qemu-user-static
```

No other step needs root.

## 4.3. Settings

Settings are optional and in `local.conf`:

| Variable | Meaning |
| --- | --- |
| `GTA8_DTB` | Device tree, see [Building the Images](02-installing.md#23-building-the-images) |
| `GTA8_MIRROR` | Arch Linux ARM mirror |
| `QEMU_AARCH64` | Path of a static qemu-aarch64 |

## 4.4. Changing the Image

`tools/image-packages.txt` lists the packages of the image.

To change a package of this repository:

1. Edit the files in `packages/`.
2. Increase `pkgrel` in the PKGBUILD.
3. Update the checksums and build the package:

   ```
   % tools/update-checksums.sh PACKAGE
   % tools/build-packages.sh PACKAGE
   ```
