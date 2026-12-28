# Suspend

## Hardware

The power key and the cover switch wake the tablet.

## State

Suspend and wake-up work with the power key, the cover, and the idle timer.
An alarm of the Clock application wakes the tablet.
The power use during suspend is not measured.

## Findings

- With `regulatory.db` missing from the initramfs, the kernel waits 60 seconds for it after the start.
  A suspend during this time stops with a dark screen until the wait ends.
  The initramfs of `device-samsung-gta8` contains the file.
- When the cover opens within a few seconds after it closes, the tablet wakes up, but the screen can stay dark.
  The power key turns it on.

## Next Steps

1. Measure the battery drain during a night of suspend.
2. Find out why the screen stays dark after a short close of the cover.
