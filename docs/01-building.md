# Chapter 1. Building

## 1.1. Synopsis

This chapter describes how to build the packages and the images on a computer with Arch Linux.

Read this chapter to learn:

- Which tools and files are needed.
- How to build the images.
- How to change a package or update the kernel.

## 1.2. Requirements

- A computer with Arch Linux, x86-64 or aarch64, and 30 GB of free space.
- A normal user account with a range in `/etc/subuid` and `/etc/subgid`.
- The Samsung firmware package (stock ROM) of the SM-X200, a ZIP file of about 5 GB.

Install the tools:

```
# pacman -S --needed base-devel aarch64-linux-gnu-gcc android-tools bc cpio dtc e2fsprogs git lz4 python qemu-user-static
```

No other step needs root.

## 1.3. Building the Images

1. Unpack the `AP` file from the Samsung firmware package, and extract the firmware from it:

   ```
   % bsdtar -xf SM-X200.zip 'AP_*'
   % tools/extract-firmware.sh AP_*.tar.md5
   ```

   The `AP` file contains the system of the ROM.
   A `.tar.md5` file is a tar archive with its checksum at the end.

2. Select the device tree for the motion sensor of the tablet in `local.conf`:

   ```
   GTA8_DTB=ums512-samsung-gta8-bmi220.dtb
   ```

   | Sensor | Device tree |
   | --- | --- |
   | Bosch BMI320 | `ums512-samsung-gta8.dtb` (default) |
   | Bosch BMI220 | `ums512-samsung-gta8-bmi220.dtb` |

   With the wrong device tree, only the motion sensor does not work.
   It can be changed after the installation, see [Boot Settings](02-installing.md#29-boot-settings).

3. Build the packages and the images:

   ```
   % tools/build-packages.sh
   % tools/build-image.sh
   ```

The images are in `out/`.

## 1.4. Settings

Settings are optional and in `local.conf`:

| Variable | Meaning |
| --- | --- |
| `GTA8_DTB` | Device tree, see [Building the Images](#13-building-the-images) |
| `GTA8_MIRROR` | Arch Linux ARM mirror |
| `QEMU_AARCH64` | Path of a static qemu-aarch64 |

## 1.5. Changing the Image

`tools/image-packages.txt` lists the packages of the image.

To change a package of this repository:

1. Edit the files in `packages/`.
2. Increase `pkgrel` in the PKGBUILD.
3. Update the checksums and build the package:

   ```
   % tools/update-checksums.sh PACKAGE
   % tools/build-packages.sh PACKAGE
   ```

## 1.6. Updating the Kernel

1. Set `pkgver` in `packages/linux-samsung-gta8/PKGBUILD`.
2. Update the checksums and build the package:

   ```
   % tools/update-checksums.sh linux-samsung-gta8
   % tools/build-packages.sh linux-samsung-gta8
   ```

3. If a patch does not apply, correct it and repeat step 2.

To add new work of librehat, compare that kernel with the release it is based on, and update the patch of the hardware part.

New kernel patches change one thing each, describe the problem, and pass `scripts/checkpatch.pl`.
