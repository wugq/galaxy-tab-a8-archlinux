# Chapter 5. Upstream Sources

## 5.1. Synopsis

This chapter lists the origin of each part and describes how to update the kernel.

## 5.2. Origin of the Parts

The system is Arch Linux ARM, the desktop is KDE Plasma Mobile, and the kernel is the stable release from kernel.org.
This repository adds:

| Part | Origin |
| --- | --- |
| Kernel patches 0001 to 0011 | Kernel of librehat, one patch for each part of the hardware |
| Kernel patches 0020 to 0025 | This repository: BMI220 motion sensor and audio fixes |
| Kernel `config` | `gta8_defconfig` of librehat |
| Boot stub, Bluetooth tool, ALSA, udev, KWin, power, and home screen settings | Nura packages of librehat |
| `plasma-mobile.service` | KDE, not included in the Arch package |

The kernel patches name their source commit and authors.
All other files from upstream are downloaded at a fixed version during the build.

## 5.3. Differences from Nura

- systemd sets up the network over USB, not the initramfs.
- `gta8-mkbootimg` creates the boot image.
- A pacman hook corrects the task switcher of Plasma Mobile for Qt 6.12.

## 5.4. Updating the Kernel

1. Set `pkgver` in `packages/linux-samsung-gta8/PKGBUILD`.
2. Update the checksums and build the package:

   ```
   % tools/update-checksums.sh linux-samsung-gta8
   % tools/build-packages.sh linux-samsung-gta8
   ```

3. If a patch does not apply, correct it and repeat step 2.

To add new work of librehat, compare that kernel with the release it is based on, and update the patch of the hardware part.

New kernel patches change one thing each, describe the problem, and pass `scripts/checkpatch.pl`.
