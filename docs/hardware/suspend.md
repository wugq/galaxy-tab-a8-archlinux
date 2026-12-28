# Suspend

## Hardware

The power key and the cover switch wake the tablet.

## State

Suspend and wake-up work with the power key, the cover, and the idle timer.
An alarm of the Clock application wakes the tablet.
The screen can stay dark when the cover opens a few seconds after it closes.
The power key turns it on.
The power use during suspend is not measured.

## Findings

- With `regulatory.db` missing from the initramfs, the kernel waits 60 seconds for it after the start.
  A suspend during this time stops with a dark screen until the wait ends.
  The initramfs of `device-samsung-gta8` contains the file.
- An I2C device that does not answer stops the suspend.
  The start of the GPS coprocessor caused this for the sensors, see [GPS](gps.md#effect-on-the-sensors).
- When the screen stays dark after a short close of the cover, the tablet itself is awake.

## Next Steps

1. Measure the battery drain during a night of suspend.
2. Find out why the screen stays dark after a short close of the cover.
