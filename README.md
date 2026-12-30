# Arch Linux on the Samsung Galaxy Tab A8

This repository builds an Arch Linux image with KDE Plasma Mobile for the Samsung Galaxy Tab A8 10.5 (2021), model SM-X200.
The tablet has the processor Unisoc Tiger T618 (UMS512), and other projects call it `gta8wifi`.
It contains the hardware support and the Linux and KDE settings that the tablet needs.
The packaging and the defaults follow Nura.

> [!WARNING]
> This is an unofficial project, without a connection to Samsung, Arch Linux, KDE, or Nura.
> The installation erases all files on the tablet and permanently trips its Knox warranty bit.
> A mistake can make the tablet unable to start. Use it at your own risk.

## State

The display, touchscreen, Wi-Fi, Bluetooth, speakers, microphones, cameras, USB devices, GPS, suspend, and automatic rotation work.
Headphones and the microSD slot are not tested.
Vibration does not work.
[Hardware](docs/03-hardware.md) has the complete list.

Only one tablet was tested.
Other tablets of this model can have other parts.

There are no finished images, because they contain firmware of Samsung.

## What This Repository Adds

Most of the hardware support comes from [librehat's port](https://github.com/librehat/gta8-sm-x200-linux).
These parts are new or extended here:

| Part | Added here | Base |
| --- | --- | --- |
| [GPS](docs/hardware/gps.md) | Driver for the receiver in the UWE5622, start of its coprocessor, assistance data, and a description of the protocol | Trusty drivers of Android, UWE5622 driver of Unisoc |
| [Video decoder](docs/hardware/video-decoder.md) | V4L2 driver for H.264 on the UMS512, used by Firefox through VA-API | Driver of the Xiaomi Redmi A5 port, asahi-va-driver |
| [Cameras](docs/hardware/camera.md) | Driver for the GC8034 rear camera, corrections of the camera interface, and autofocus and colors in libcamera | Camera drivers of librehat's port, work of others for libcamera, see [Credits](#credits) |
| [Motion sensor](docs/hardware/motion-sensor.md) | Support for the BMI220 | `bmi270` driver of Linux |
| [Temperature](docs/hardware/temperature.md) | Sensors of the UMS512, and a lower clock speed when it is hot | `sprd-thermal` driver of Linux |
| [USB](docs/hardware/usb.md) | Correction for USB devices on a hub that charges the tablet | Type-C driver of librehat's port |
| [Audio](docs/hardware/audio.md) | Correction of a crash when a stopped stream starts again | Audio drivers of librehat's port |

The pages also list what does not work and what is not tested.
They can help with other devices that have the Unisoc T610 or T618, but nothing was tested on another device.

The drivers are patches for the kernel in this repository.
They are not a part of the official Linux kernel, and its maintainers did not review them.

## Documentation

1. [Building](docs/01-building.md)
2. [Installing](docs/02-installing.md)
3. [Hardware](docs/03-hardware.md), with a page for each larger part

## Layout

| Path | Content |
| --- | --- |
| `packages/linux-samsung-gta8` | Kernel from kernel.org and the patches for the tablet |
| `packages/firmware-samsung-gta8` | Firmware of the tablet |
| `packages/device-samsung-gta8` | Boot image, network, Bluetooth, and audio settings |
| `packages/device-samsung-gta8-plasma-mobile` | Plasma Mobile session and defaults |
| `packages/libcamera-gta8` | libcamera of Arch Linux ARM with the cameras of the tablet |
| `packages/libva-driver-samsung-gta8` | VA-API driver for the video decoder |
| `packages/plasma-camera-gta8` | Camera application of KDE with patches for the orientation and the video format |
| `packages/gta8-gnss-assist` | Faster first position of the GNSS receiver |
| `packages/gta8-mode-switch` | Switch between the tablet mode and the Plasma desktop, with the maintainer's settings, not in the image |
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
- [The mainline work for the Unisoc UMS9230](https://codeberg.org/ums9230-mainline/linux) and other drivers by Otto Pflüger, which are in that port
- The GPL kernel sources of Unisoc, Samsung, and Novatek, for the Wi-Fi, Bluetooth, and touchscreen drivers
- [Android](https://android.googlesource.com/kernel/google-modules/trusty), for the Trusty drivers
- [EberhartLeberhart's port of the Xiaomi Redmi A5](https://github.com/EberhartLeberhart/Mainline-Linux-f-r-das-Xiaomi-Redmi-A5-serenity-), whose driver is the base of our video decoder driver
- The rkvdec driver of Linux by Collabora, for a table of the video decoder
- [Rockchip's kernel](https://github.com/rockchip-linux/kernel), for the register table of the rear camera
- [asahi-va-driver](https://github.com/AsahiLinux/asahi-va-driver) by Ondrej Jirman, the base of the VA-API driver
- [libcamera](https://libcamera.org), and the authors of the work that our patches port to it: Milan Zamazal and Simeon Huang for the autofocus, Marco Ziliani for the power of the lens, Laurent Pinchart for the white balance, and Robert Mader for the limit of the picture size
- [Foliate](https://johnfactotum.github.io/foliate/) by John Factotum, the e-book reader
- [Rime](https://rime.im), for the tables of the Chinese stroke input: [rime-stroke](https://github.com/rime/rime-stroke) and [rime-pinyin-simp](https://github.com/rime/rime-pinyin-simp)
- The [International GNSS Service](https://igs.org) and the BKG in Germany, for the satellite orbits of the GNSS assistance
- [ChromiumOS EC](https://chromium.googlesource.com/chromiumos/platform/ec), for the motion sensor's data of Bosch

The AI agents Claude, Codex, and Grok took part in it.

## License

The files of this repository are under the MIT license, see [LICENSE](LICENSE), unless the file or its package names another one.
The patches have the licenses of the software that they change.
Some files of that software have other licenses, which its `PKGBUILD` lists:

| Patches | License |
| --- | --- |
| `packages/linux-samsung-gta8` | [GPL-2.0](LICENSES/GPL-2.0-only.txt) |
| `packages/libva-driver-samsung-gta8` | GPL-3.0 or later, see its [COPYING](packages/libva-driver-samsung-gta8/COPYING) |
| `packages/libcamera-gta8` | [LGPL-2.1 or later](LICENSES/LGPL-2.1-or-later.txt), the new tuning files CC0-1.0 |
| `packages/plasma-camera-gta8` | GPL-3.0 or later, the new files [GPL-2.0](LICENSES/GPL-2.0-only.txt) or later |
| `packages/foliate-pdfjs` | GPL-3.0 or later |

`tools/extract-firmware.sh` takes the other firmware from the user's own firmware package.
It belongs to Samsung and its suppliers. Do not distribute it, the package `firmware-samsung-gta8`, or an image that contains it.

The motion sensor's data in `packages/firmware-samsung-gta8` is from Bosch Sensortec, under the [BSD-3-Clause license](packages/firmware-samsung-gta8/LICENSE.Bosch).
