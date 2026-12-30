# Chapter 3. Hardware

## 3.1. Synopsis

This chapter lists the hardware of the SM-X200 and its state on Arch Linux.

The states are:

| State | Meaning |
| --- | --- |
| Works | Used on a tablet running Arch Linux |
| Untested | Support is present, the function is not tested |
| Unsupported | No working driver, or turned off because it does not work |

Samsung uses parts from several vendors in this model.
The tables name the parts of the tested tablet.
Some names link to a page with details.

## 3.2. System

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| Processor | Unisoc Tiger T618 (UMS512), 2 Cortex-A75 and 6 Cortex-A55 | `sprd-ums512-cpudvfs` | Works |
| Storage | eMMC, 64 GB | `sdhci_sprd_r11` | Works |
| microSD slot | | `sdhci_sprd_r11` | Untested |
| Battery gauge | SC2730 | `sc27xx-fgu` | Works |
| Charger | SGM41542 | `sgm4154x-charger` | Works |
| [USB network](hardware/usb.md) | | `musb-sprd` | Works |
| [USB devices (host mode)](hardware/usb.md) | | `musb-sprd`, `sc27xx-typec-pd` | Untested |
| [Suspend](hardware/suspend.md) | | | Works |
| [Processor temperature](hardware/temperature.md) | | | Works |

## 3.3. Display and Input

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| Display and backlight | 1200x1920 | `ums512-dpu` | Works |
| GPU | Mali-G52 | `panfrost` | Works |
| Touchscreen | Novatek NT36523B | `NVT-ts` | Works |
| Power and volume keys | | `gpio-keys` | Works |
| Cover switch | Hall sensor | `gpio-keys` | Works |
| [Vibration](hardware/vibration.md) | | | Unsupported |

## 3.4. Wireless

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| Wi-Fi | Unisoc UWE5622 | `sprdwl_ng` | Works |
| Bluetooth | Unisoc UWE5622 | `sprdbt_tty` | Works |
| [GPS](hardware/gps.md) | Unisoc UWE5622 | `gnss-sprd` | Works |

## 3.5. Audio and Video

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| [Speakers](hardware/audio.md) | 4 Awinic AW88266 | `aw88261` | Works |
| [Microphones](hardware/audio.md) | SC2730 | `sc2730-audio-codec` | Works |
| [Headphones](hardware/audio.md) | SC2730 | `sc2730-audio-codec` | Untested |
| [Video decoder](hardware/video-decoder.md) | UMS512 VSP | `sprd-vsp` | Works |
| [Rear camera](hardware/camera.md) | GalaxyCore GC8034, 8 MP | `gc8034`, `sprd-camsys` | Works |
| [Front camera](hardware/camera.md) | Hynix HI556, 5 MP | `hi556`, `sprd-camsys` | Works |

## 3.6. Sensors

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| [Motion](hardware/motion-sensor.md) | Bosch BMI220 | `bmi270_i2c` | Works |
| Light | LTR-308 | `ltrf216a` | Untested |
| Light and proximity | STK3311 | `stk3310` | Untested |
| Magnetic field | QMC6308 | `qmc6308` | Untested |
