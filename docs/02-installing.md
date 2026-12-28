# Chapter 2. Installing

## 2.1. Synopsis

This chapter describes how to build the images and write them to the tablet.

Read this chapter to learn:

- What is needed before the installation.
- How to build the images.
- How to write the images with Heimdall.
- How to replace only the kernel.

> [!WARNING]
> The installation erases all files on the tablet.

## 2.2. Requirements

- An SM-X200 with an unlocked bootloader.
- A computer with Arch Linux, prepared as described in [Requirements](04-building.md#42-requirements).
- [Heimdall](https://git.sr.ht/~grimler/Heimdall) and a USB cable.
- The Samsung firmware package of the tablet. It is also the way back to Android.

## 2.3. Building the Images

1. Extract the firmware from the `AP` file of the Samsung firmware package:

   ```
   % tools/extract-firmware.sh AP_X200.tar.md5
   ```

2. Select the device tree for the motion sensor of the tablet in `local.conf`:

   ```
   GTA8_DTB=ums512-samsung-gta8-bmi220.dtb
   ```

   | Sensor | Device tree |
   | --- | --- |
   | Bosch BMI320 | `ums512-samsung-gta8.dtb` (default) |
   | Bosch BMI220 | `ums512-samsung-gta8-bmi220.dtb` |

   With the wrong device tree, only the motion sensor does not work.
   It can be changed after the installation, see [Boot Settings](03-using.md#36-boot-settings).

3. Build the packages and the images:

   ```
   % tools/build-packages.sh
   % tools/build-image.sh
   ```

The images are in `out/`.

## 2.4. Partitions

The installation writes three partitions:

| Partition | Image |
| --- | --- |
| `boot` | `boot.img` |
| `dtbo` | `dtbo.img` |
| `userdata` | `rootfs.img` |

> [!CAUTION]
> Do not write `vbmeta`, including the "disabled" image of other guides.
> The tablet can become unable to start.
> Do not change the partition table or any other partition.

## 2.5. Writing the Images

1. Verify the images:

   ```
   % cd out
   % sha256sum -c SHA256SUMS
   ```

2. Turn off the tablet.
3. Hold both volume keys and connect the USB cable.
4. Press the volume up key to enter Download Mode.
5. Write the images:

   ```
   % heimdall flash --wait --boot boot.img --dtbo dtbo.img --userdata rootfs.img
   ```

The tablet restarts when Heimdall finishes.
The first start takes longer, because the file system grows to the size of the partition.

Continue with [Using the System](03-using.md).

## 2.6. Replacing Only the Kernel

Write only `boot` to keep all files:

```
% heimdall flash --wait --boot boot.img
```

The kernel modules on the tablet must have the same version as the kernel, see [Updating](03-using.md#35-updating).
