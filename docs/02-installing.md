# Chapter 2. Installing

## 2.1. Synopsis

This chapter describes how to write the images to the tablet, log in, and update the system.

Read this chapter to learn:

- How to write the images with Heimdall.
- How to log in and change the default password.
- How to connect over USB and Wi-Fi.
- How to update the system and the kernel.

> [!WARNING]
> The installation erases all files on the tablet.

## 2.2. Requirements

- An SM-X200 with an unlocked bootloader.
- The images, see [Building](01-building.md).
- [Heimdall](https://git.sr.ht/~grimler/Heimdall) and a USB cable.
- The Samsung firmware package of the tablet, to go back to Android.

## 2.3. Partitions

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

## 2.4. Writing the Images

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

## 2.5. Logging In

Plasma Mobile starts automatically and shows the lock screen.
The PIN is the password of the account:

| Account | Password |
| --- | --- |
| `user` | `147147` |

The password is public.
Change it after the first login:

```
% passwd
```

The lock screen has a number pad, so use only digits.

The `root` account is locked.
Use sudo(8) for administration.

## 2.6. Network over USB

The tablet has the address `172.16.42.1` on the USB cable and assigns an address to the computer.
Connect with ssh(1):

```
% ssh user@172.16.42.1
```

Password logins work only over USB.
Logins over Wi-Fi need a key.
Install it over USB:

```
% ssh-copy-id user@172.16.42.1
```

## 2.7. Wi-Fi

Use the Wi-Fi page of the settings, or nmcli(1):

```
% nmcli device wifi connect NETWORK --ask
```

## 2.8. Updating

Update Arch Linux with pacman(8):

```
# pacman -Syu
```

The image contains only English and the languages selected during the build, and no manual pages.
`NoExtract` in `/etc/pacman.conf` lists the files that pacman(8) skips.
After a change of the list, reinstall the packages that contain the files.

The packages of this repository are not on a server.
Copy new versions to the tablet and install them:

```
# pacman -U linux-samsung-gta8-*.pkg.tar.zst
```

A pacman hook creates `/boot/boot.img` when the kernel or the initramfs changes.
It does not write the `boot` partition.
Write it before restarting:

```
# dd if=/boot/boot.img of=/dev/disk/by-partlabel/boot bs=4M conv=fsync
```

> [!IMPORTANT]
> Without this step, the old kernel starts and does not find its modules.

## 2.9. Boot Settings

`/etc/samsung-gta8/boot.conf` selects the device tree and the kernel command line.
After a change, create the boot image and write it as shown in [Updating](#28-updating):

```
# gta8-mkbootimg
```

## 2.10. Recovery

The initramfs has no rescue system.
If the tablet does not start, write a working `boot.img` in Download Mode.
This keeps all files:

```
% heimdall flash --wait --boot boot.img
```

The kernel modules on the tablet must have the same version as the kernel.
