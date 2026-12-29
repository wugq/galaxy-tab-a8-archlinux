# Arch Linux on the Samsung Galaxy Tab A8

This repository builds an Arch Linux image with KDE Plasma Mobile for the Samsung Galaxy Tab A8 10.5 (2021), model SM-X200.
It contains the hardware support and the Linux and KDE settings that the tablet needs.
The packaging and the defaults follow Nura.

## Documentation

1. [Building](docs/01-building.md)
2. [Installing](docs/02-installing.md)
3. [Hardware](docs/03-hardware.md)

## Layout

| Path | Content |
| --- | --- |
| `packages/linux-samsung-gta8` | Kernel from kernel.org and the patches for the tablet |
| `packages/firmware-samsung-gta8` | Firmware of the tablet |
| `packages/device-samsung-gta8` | Boot image, network, Bluetooth, and audio settings |
| `packages/device-samsung-gta8-plasma-mobile` | Plasma Mobile session and defaults |
| `packages/libcamera` | libcamera of Arch Linux ARM with the cameras of the tablet, not in the image |
| `packages/libva-driver-samsung-gta8` | VA-API driver for the video decoder, not in the image |
| `packages/gta8-gnss-assist` | Faster first position of the GNSS receiver, not in the image |
| `packages/gta8-mode-switch` | Switch between the tablet mode and the Plasma desktop, not in the image |
| `packages/gta8-gpstest` | Test program for the GNSS receiver, not in the image |
| `packages/gta8-cameratest` | Test program for the cameras, not in the image |
| `packages/foliate-pdfjs` | E-book reader Foliate with touch selection, and scrolling and highlights in PDF files, not in the image |
| `packages/plasma-keyboard-stroke` | Chinese stroke input for the touch keyboard, not in the image |
| `tools/` | Build scripts and the package list of the image |

## Credits

This work is built on:

- [Linux](https://www.kernel.org)
- [Arch Linux ARM](https://archlinuxarm.org)
- [KDE](https://kde.org)
- [Nura](https://nura.eco), formerly postmarketOS, whose way of building and setting up a tablet we follow
- [librehat's port to this tablet](https://github.com/librehat/gta8-sm-x200-linux) and the Nura packages for it, by Simeon Huang, the base of our hardware support
- [EberhartLeberhart's port of the Xiaomi Redmi A5](https://github.com/EberhartLeberhart/Mainline-Linux-f-r-das-Xiaomi-Redmi-A5-serenity-), whose driver showed how the video decoder works
- The rkvdec driver of Linux by Collabora, for a table of the video decoder
- [Rockchip's kernel](https://github.com/rockchip-linux/kernel), for the register table of the rear camera
- [asahi-va-driver](https://github.com/AsahiLinux/asahi-va-driver) by Ondrej Jirman, the base of the VA-API driver
- [libcamera](https://libcamera.org), and the authors of the work that our patches port to it: Milan Zamazal and Simeon Huang for the autofocus, Marco Ziliani for the power of the lens, Laurent Pinchart for the white balance, and Robert Mader for the limit of the picture size
- [Foliate](https://johnfactotum.github.io/foliate/) by John Factotum, the e-book reader
- [Rime](https://rime.im), for the tables of the Chinese stroke input: [rime-stroke](https://github.com/rime/rime-stroke) and [rime-pinyin-simp](https://github.com/rime/rime-pinyin-simp)
- The [International GNSS Service](https://igs.org) and the BKG in Germany, for the satellite orbits of the GNSS assistance

The AI agents Claude, Codex, and Grok took part in it.

## License

The files of this repository are under the MIT license, see [LICENSE](LICENSE), unless the file or its package names another one.
The patches have the licenses of the software that they change:

| Patches | License |
| --- | --- |
| `packages/linux-samsung-gta8` | GPL-2.0 |
| `packages/libva-driver-samsung-gta8` | GPL-3.0 or later, see its [COPYING](packages/libva-driver-samsung-gta8/COPYING) |
| `packages/libcamera` | LGPL-2.1 or later |
| `packages/foliate-pdfjs` | GPL-3.0 or later |

The motion sensor's data in `packages/firmware-samsung-gta8` is from Bosch Sensortec, under the [BSD-3-Clause license](packages/firmware-samsung-gta8/LICENSE.Bosch).
