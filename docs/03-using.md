# Chapter 3. Using the System

## 3.1. Synopsis

This chapter describes the first login, the network, and updates.

Read this chapter to learn:

- How to log in and change the default password.
- How to connect over USB and Wi-Fi.
- How to update the system and the kernel.

## 3.2. Logging In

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

## 3.3. Network over USB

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

## 3.4. Wi-Fi

Use the Wi-Fi page of the settings, or nmcli(1):

```
% nmcli device wifi connect NETWORK --ask
```

## 3.5. Updating

Update Arch Linux with pacman(8):

```
# pacman -Syu
```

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

## 3.6. Boot Settings

`/etc/samsung-gta8/boot.conf` selects the device tree and the kernel command line.
After a change, create the boot image and write it as shown in [Updating](#35-updating):

```
# gta8-mkbootimg
```

## 3.7. Recovery

The initramfs has no rescue system.
If the tablet does not start, write a working `boot.img` in Download Mode, see [Replacing Only the Kernel](02-installing.md#26-replacing-only-the-kernel).
