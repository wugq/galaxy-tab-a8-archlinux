# GPS

## Hardware

The receiver is part of the Unisoc UWE5622, the chip for Wi-Fi and Bluetooth.
Its firmware is in the `gnssmodem` partition.
The stock system reaches it through PMSYS, a coprocessor of the SoC with signed firmware.

## State

The receiver does not work on Linux.
On the same tablet, the stock Android system gets a position with GPS and BeiDou, so the hardware is good.

## Findings

The results are from experiments with Nura and Arch Linux on the same tablet.

- The stock device tree routes the receiver data through channel 7 of the PMSYS mailbox (`data0_gnss`).
- PMSYS stays in reset after a normal start.
  Its firmware has to be verified by Trusty, the secure system of the SoC, before it runs.
- Linux connects to the Trusty service `kernelbootcp`.
  The first request, `unlock_ddr`, contains a sleep of 50 ms in the secure firmware.
- The request succeeds after 63 ms when both of these conditions are met:

  | Cores stay on | Linux lets Trusty run | Result |
  | --- | --- | --- |
  | Yes | No | No reply |
  | No | Yes | No reply, stops in the sleep |
  | Yes | Yes | Success |

  Each combination was tested once, on Arch Linux with test modules.
- The secure firmware uses a timer of the processor core for the sleep.
  The results indicate that the timer is lost when Linux turns the idle core off.
- On the stock kernel, interrupt SGI 13 tells Linux to let Trusty continue.
  In the test, a module called Trusty on each core every 10 ms instead.
- The kernel of this repository does not contain the Trusty and PMSYS drivers of these experiments.

## Next Steps

1. Let Trusty verify the firmware of PMSYS.
2. Start PMSYS and get an answer on the mailbox.
3. Write a driver that keeps the cores on during a request and handles SGI 13.
4. Connect channel 7 to the GNSS subsystem of Linux.
