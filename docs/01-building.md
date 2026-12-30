# Chapter 1. Building

## 1.1. Synopsis

This chapter describes how to build the packages and the images on a computer with Arch Linux.

Read this chapter to learn:

- Which tools and files are needed.
- How to build the images.
- How to change a package or update the kernel.

## 1.2. Requirements

- An x86-64 computer with Arch Linux, an Internet connection, and 30 GB of free space.
- A normal user account with a range in `/etc/subuid` and `/etc/subgid`.
- The Samsung firmware package (stock ROM) of the SM-X200, a ZIP file of about 5 GB.
  Use the version that is installed on the tablet.

Install the tools:

```
# pacman -S --needed base-devel aarch64-linux-gnu-gcc android-tools bc cmake cpio dtc e2fsprogs git kconfig ki18n lz4 meson ninja python python-jinja python-ply python-yaml qemu-user-static qt6-declarative
```

No other step needs root.

## 1.3. Building the Images

Run the commands in the top directory of the repository.
The scripts download the Linux source, the Arch Linux packages, and one file of KDE.

1. Unpack the `AP` and `BL` files from the Samsung firmware package, and extract the firmware from them:

   ```
   % bsdtar -xf FIRMWARE.zip 'AP_*' 'BL_*'
   % tools/extract-firmware.sh AP_*.tar.md5 BL_*.tar.md5
   ```

   Replace `FIRMWARE.zip` with the name of the package.
   The `AP` file contains the system of the ROM, and the `BL` file contains the firmware that starts before it.
   A `.tar.md5` file is a tar archive with its checksum at the end.

2. If the tablet has the Bosch BMI220 as its [motion sensor](hardware/motion-sensor.md), create the file `local.conf` with this line.
   Otherwise, skip this step:

   ```
   GTA8_DTB=ums512-samsung-gta8-bmi220.dtb
   ```

   | Sensor | Device tree |
   | --- | --- |
   | Bosch BMI320 | `ums512-samsung-gta8.dtb` (default) |
   | Bosch BMI220 | `ums512-samsung-gta8-bmi220.dtb` |

   The device trees differ only in this sensor.
   If the sensor is unknown, use the default.
   If the screen does not rotate after the installation, select the other one, see [Boot Settings](02-installing.md#210-boot-settings).

3. Build the packages of the image, and the images:

   ```
   % tools/build-packages.sh firmware-samsung-gta8 linux-samsung-gta8 device-samsung-gta8 device-samsung-gta8-plasma-mobile
   % tools/build-image.sh
   ```

When both commands succeed, `out/` contains `boot.img`, `dtbo.img`, `rootfs.img`, and `SHA256SUMS`.

The other packages in `packages/` are optional.
Give their names to `tools/build-packages.sh` to build them.
`foliate-pdfjs` needs `glib2-devel`, `gjs`, `gtk4`, `libadwaita`, and `webkitgtk-6.0` on the computer.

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
2. Increase `pkgver` of a `device-*` package, or `pkgrel` of another package, in the PKGBUILD.
3. Update the checksums and build the package:

   ```
   % tools/update-checksums.sh PACKAGE
   % tools/build-packages.sh PACKAGE
   ```

4. Install the package from `build/repo/` on the tablet, see [Updating](02-installing.md#29-updating), or build a new image with `tools/build-image.sh`.

An aarch64 package with `makedepends`, such as `libcamera-gta8`, links with libraries of the tablet.
For it, `tools/build-packages.sh` first runs `tools/make-sysroot.sh`, which downloads these packages from Arch Linux ARM, verifies their signatures, and unpacks them into `build/sysroot`.
The PKGBUILD passes `tools/meson-aarch64.ini` to meson through the variable `GTA8_MESON_CROSS`, or `tools/cmake-aarch64.cmake` to CMake through `GTA8_CMAKE_TOOLCHAIN`.
Programs that run during such a build, for example those of Qt, come from the computer and need the same version as on the tablet.
Name every library that the package needs in `makedepends` or in the `depends` of the whole PKGBUILD, because the sysroot is made new each time.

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
