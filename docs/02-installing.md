# Chapter 2. Installing

## 2.1. Synopsis

This chapter describes how to write the images to the tablet, log in, and update the system.

Read this chapter to learn:

- How to unlock the bootloader.
- How to write the images with Heimdall.
- How to log in and change the default password.
- How to connect over USB and Wi-Fi.
- How to update the system and the kernel.
- How to go back to Android.

> [!WARNING]
> Unlocking the bootloader and writing the images each erase all files on the tablet.
> Back up the files first.

## 2.2. Requirements

- An SM-X200. The LTE model SM-X205 is not tested.
- The images, see [Building](01-building.md).
- [Heimdall](https://git.sr.ht/~grimler/Heimdall) 2.2.2 on the computer, and a USB cable.
- The Samsung firmware package of the tablet, to go back to Android, see [Going Back to Android](#212-going-back-to-android).

## 2.3. Unlocking the Bootloader

Skip this section if the bootloader is unlocked.

> [!WARNING]
> A system that is not from Samsung permanently trips the Knox warranty bit of the tablet.
> Samsung services that depend on Knox then stop working on Android too.

1. Start Android and connect to Wi-Fi.
2. Open **Settings**, **About tablet**, **Software information**, and tap **Build number** seven times.
3. Turn on **OEM unlocking** in **Settings**, **Developer options**.
4. Turn off the tablet.
5. Hold both volume keys and connect the USB cable to the computer.
6. Hold the volume up key on the warning screen until the unlock screen appears.
7. Read the screen.
   If it offers to unlock the bootloader, press the volume up key to confirm.
   Otherwise, stop and restart the tablet.

The tablet erases its files and restarts.
To confirm the result, start Android, turn on the developer options again, and check that **OEM unlocking** is shown as unlocked.
Do not lock the bootloader again while Arch Linux is installed.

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

   Do not continue if a file fails.

2. Turn off the tablet.
3. Hold both volume keys and connect the USB cable.
4. Press the volume up key briefly to enter Download Mode.
5. Write the images:

   ```
   % heimdall flash --wait --boot boot.img --dtbo dtbo.img --userdata rootfs.img
   ```

The tablet restarts when Heimdall finishes.
The first start takes longer, because the file system grows to the size of the partition.

## 2.6. Logging In

Plasma Mobile starts automatically and shows the lock screen.
The PIN is the password of the account:

| Account | Password |
| --- | --- |
| `user` | `147147` |

The password is public.
Change it after the first login, in the terminal of the tablet:

```
% passwd
```

The lock screen has a number pad, so use only digits.

The `root` account is locked.
Use sudo(8) for administration.

## 2.7. Network over USB

The tablet has the address `172.16.42.1` on the USB cable and assigns an address to the computer.
Connect with ssh(1):

```
% ssh user@172.16.42.1
```

Password logins work only at this address.
Logins at the Wi-Fi address need a key.
A Wi-Fi network with the same addresses can bypass this rule, so change the default password.

Install the key of the computer over USB:

```
% ssh-copy-id user@172.16.42.1
```

## 2.8. Wi-Fi

Use the Wi-Fi page of the settings, or nmcli(1):

```
% nmcli device wifi connect NETWORK --ask
```

## 2.9. Updating

Update Arch Linux with pacman(8):

```
# pacman -Syu
```

The image contains only English and no manual pages.
`NoExtract` in `/etc/pacman.conf` lists the files that pacman(8) skips.
After a change of the list, reinstall the packages that contain the files.

The packages of this repository are not on a server, including those that are not in the image.
Copy a package from `build/repo/` on the computer to the tablet:

```
% scp build/repo/linux-samsung-gta8-VERSION-aarch64.pkg.tar.zst user@172.16.42.1:
```

Install it on the tablet:

```
# pacman -U linux-samsung-gta8-VERSION-aarch64.pkg.tar.zst
```

A pacman hook creates `/boot/boot.img` when an update changes the kernel or the files of the initramfs.
It does not write the `boot` partition.
Write it before restarting:

```
# dd if=/boot/boot.img of=/dev/disk/by-partlabel/boot bs=4M conv=fsync
```

> [!IMPORTANT]
> Without this step, the old kernel starts and does not find its modules.

## 2.10. Boot Settings

`/etc/samsung-gta8/boot.conf` selects the device tree and the kernel command line.
After a change, create the boot image and write it as shown in [Updating](#29-updating):

```
# gta8-mkbootimg
```

## 2.11. Recovery

The initramfs has no rescue system.
If the tablet does not start, write a working `boot.img` in Download Mode.
Its kernel must have the same version as the kernel modules on the tablet, so keep the `boot.img` of the installed kernel.
This keeps all files:

```
% heimdall flash --wait --boot boot.img
```

If the root file system is damaged, write all images again as shown in [Writing the Images](#25-writing-the-images).
This erases all files.

## 2.12. Going Back to Android

> [!NOTE]
> This is not tested on our tablet.

The installation changes only `boot`, `dtbo`, and `userdata`.
Android needs its own `boot` and `dtbo` again, and an empty `userdata`.
Use the Samsung firmware package of the version that was installed on the tablet.
This erases all files.

1. Extract the images from the `AP` file:

   ```
   % mkdir android
   % tar -xf AP_*.tar.md5 -C android --wildcards 'boot.img*' 'dtbo.img*'
   ```

   If the names end in `.lz4`, unpack the files with lz4(1).

2. Write them in Download Mode:

   ```
   % heimdall flash --wait --boot android/boot.img --dtbo android/dtbo.img
   ```

3. Start the recovery system of Android, and select **Wipe data/factory reset**.

Do not lock the bootloader before Android starts.
