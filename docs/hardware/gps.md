# GPS

## Hardware

The receiver is part of the Unisoc UWE5622, the chip for Wi-Fi and Bluetooth.
Its firmware is in the `gnssmodem` partition.
The stock system reaches it through PMSYS, a coprocessor of the SoC with signed firmware.

## State

The receiver does not work on Linux.
On the same tablet, the stock Android system gets a position with GPS and BeiDou, so the hardware is good.

## Findings

These results are from experiments with the Nura system on the same tablet.

- The stock device tree routes the receiver data through channel 7 of the PMSYS mailbox (`data0_gnss`).
- PMSYS stays in reset after a normal start.
  Its firmware has to be verified by Trusty, the secure system of the SoC, before it runs.
- Linux connects to the Trusty service `kernelbootcp`.
  The first start request stopped in the secure firmware before the verification.
  The last message in its log is the start of a sleep of 50 ms.
  The cause is unknown.
- The secure firmware uses a timer of the processor core for this sleep.
  Linux turns idle cores off, and no code was found that sets this timer again afterwards.
  It is not tested whether this stops the request.
- The kernel of this repository does not contain the Trusty and PMSYS drivers of these experiments.

## Next Steps

1. Repeat the start request while the cores stay on.
2. Start PMSYS with its verified firmware and get an answer on the mailbox.
3. Connect channel 7 to the GNSS subsystem of Linux.
