# Chapter 1. Hardware

## 1.1. Synopsis

This chapter lists the hardware of the SM-X200 and its state on Arch Linux.

The states are:

| State | Meaning |
| --- | --- |
| Works | Used on a tablet running Arch Linux |
| Untested | Support is present, the function is not tested |
| Broken | A driver is present, using the hardware fails |
| Unsupported | No working driver |

Samsung uses parts from several vendors in this model.
The tables name the parts of the tested tablet.

## 1.2. System

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| Processor | Unisoc UMS512 (T618), 2 Cortex-A75 and 6 Cortex-A55 | `sprd-ums512-cpudvfs` | Works |
| Storage | eMMC, 64 GB | `sdhci_sprd_r11` | Works |
| microSD slot | | `sdhci_sprd_r11` | Untested |
| Battery gauge | SC2730 | `sc27xx-fgu` | Works |
| Charger | SGM41542 | `sgm4154x-charger` | Works |
| USB network | | `musb-sprd` | Works |
| USB devices (host mode) | | `musb-sprd`, `sc27xx-typec-pd` | Untested |
| Suspend | | | Untested |
| Processor temperature | | | Unsupported |

## 1.3. Display and Input

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| Display and backlight | 1200x1920 | `ums512-dpu` | Works |
| GPU | Mali-G52 | `panfrost` | Works |
| Touchscreen | Novatek NT36523B | `NVT-ts` | Works |
| Power and volume keys | | `gpio-keys` | Untested |
| Cover switch | Hall sensor | `gpio-keys` | Untested |
| Vibration | SC2730 | `sc27xx-vibrator` | Untested |

## 1.4. Wireless

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| Wi-Fi | Unisoc UWE5622 | `sprdwl_ng` | Works |
| Bluetooth | Unisoc UWE5622 | `sprdbt_tty` | Works |
| GPS | Unisoc UWE5622 | | Unsupported |

## 1.5. Audio and Video

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| Speakers | 4 Awinic AW88266 | `aw88261` | Broken |
| Headphones, microphones | SC2730 | `sc2730-audio-codec` | Untested |
| Video decoder | | | Unsupported |
| Front and rear camera | | | Unsupported |

## 1.6. Sensors

| Hardware | Part | Driver | State |
| --- | --- | --- | --- |
| Motion | Bosch BMI220 | `bmi270_i2c` | Untested |
| Light | LTR-308 | `ltrf216a` | Untested |
| Light and proximity | STK3311 | `stk3310` | Untested |
| Magnetic field | QMC6308 | `qmc6308` | Untested |
