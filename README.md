# Arch Linux on the Samsung Galaxy Tab A8

This repository builds an Arch Linux image with KDE Plasma Mobile for the Samsung Galaxy Tab A8 10.5 (2021), model SM-X200.
It contains the hardware support and the Linux and KDE settings that the tablet needs.
The packaging and the defaults follow Nura.

## Documentation

1. [Hardware](docs/01-hardware.md)
2. [Installing](docs/02-installing.md)
3. [Using the System](docs/03-using.md)
4. [Building](docs/04-building.md)
5. [Upstream Sources](docs/05-upstream.md)

## Layout

| Path | Content |
| --- | --- |
| `packages/linux-samsung-gta8` | Kernel from kernel.org and the patches for the tablet |
| `packages/firmware-samsung-gta8` | Firmware of the tablet |
| `packages/device-samsung-gta8` | Boot image, network, Bluetooth, and audio settings |
| `packages/device-samsung-gta8-plasma-mobile` | Plasma Mobile session and defaults |
| `tools/` | Build scripts and the package list of the image |

## Credits

This work is built on:

- [Linux](https://www.kernel.org)
- [Arch Linux ARM](https://archlinuxarm.org)
- [KDE](https://kde.org)
- [Nura](https://nura.eco)
- [librehat's port to this tablet](https://github.com/librehat/gta8-sm-x200-linux)

The AI agents Claude, Codex, and Grok took part in it.

## License

The files of this repository are under the MIT license, see [LICENSE](LICENSE).
The kernel patches are under the GPL-2.0, like the kernel.
