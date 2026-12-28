# GPS

## Hardware

The receiver is part of the Unisoc UWE5622, the chip for Wi-Fi and Bluetooth.
Its firmware is in the `gnssmodem` partition.
The stock system reaches it through PMSYS, a coprocessor of the SoC with signed firmware.

## State

The receiver gets a position on Arch Linux with test modules.
The packages of this repository do not contain the driver yet, so the image has no GPS.

Results of the first position, with the tablet at a window and without data from the network:

| Item | Result |
| --- | --- |
| Time to the first position | About 6 minutes |
| Time to a position after a stop and a new start | 40 seconds |
| Satellites | 5 at the first position, then 6, GPS and BeiDou |
| Signal | 16 to 29 dB-Hz |
| Movement of the position in 30 seconds | 0.4 m at most |
| Location service (GeoClue) | Receives the position through a local socket |

The stock Android system needed 160 seconds on the same tablet.

## Findings

The results are from experiments with Nura and Arch Linux on the same tablet.

### Start of PMSYS

- PMSYS stays in reset after a normal start.
  Its firmware has to be verified by Trusty, the secure system of the SoC, before it runs.
- Linux connects to the Trusty service `kernelbootcp`.
  The first request, `unlock_ddr`, contains a sleep of 50 ms in the secure firmware.
- The request succeeds when the cores stay on and Linux lets Trusty run during the sleep.
  On the stock kernel, interrupt SGI 13 tells Linux to let Trusty continue.
  In the test, a module called Trusty on each core every 10 ms instead.
- Linux then wakes PMSYS from deep sleep and writes three parts: the firmware from the `pm_sys` partition, a calibration file, and the boot code.
  The boot code is the property `sprd,iram-data` of the stock device tree and belongs at address `0x800000`.
  Without it, PMSYS leaves the reset and does not answer.
- The request `verify_all` checks the firmware and releases the reset.
- An access to the memory at `0x800000` stops the tablet while PMSYS is in deep sleep.

### Start of the receiver

- The firmware of the receiver is loaded over SDIO by the driver for Wi-Fi and Bluetooth, built with `CONFIG_WCN_GNSS`.
- The first start only calibrates the receiver, which then stops.
  The receiver becomes ready at a second start that finds the calibration data in its memory.
- PMSYS discards every command until it receives a wake command.

### Data

- Channel 7 of the PMSYS mailbox (`data0_gnss`) carries commands and data in both directions.
  A frame has the start mark `7e7e7e7e`, a type, a subtype, the length, and checksums.

  | Frame | Direction | Meaning |
  | --- | --- | --- |
  | `04/01`, data `01 00` | To PMSYS | Wake |
  | `01/01` | To PMSYS | Satellite systems, `0x13` in the stock configuration |
  | `07/04` | To PMSYS | Start, with the time of the system |
  | `07/03` | To PMSYS | Stop |
  | `03/01` | From PMSYS | Version of the firmware |
  | `0c/01` | From PMSYS | NMEA sentences, once per second |

## Next Steps

1. Write a driver that keeps the cores on during a request to Trusty and handles SGI 13.
2. Start PMSYS and the receiver from drivers, including the second start.
3. Connect channel 7 to the GNSS subsystem of Linux, with start and stop on demand.
4. Add the location service to the image.
5. Test suspend with a running receiver.
