# Vibration

## Hardware

The SC2730 PMIC has a supply for a vibration motor.
It is unknown whether the tablet has a motor.

## State

The vibrator is disabled in the device tree.

## Findings

- Each use of the vibrator stopped the display and the touchscreen, which are one chip.
  The rest of the system continued to run, and a restart brought both back.
  This happened in two of two tests.
- The vibrator supply probably feeds this chip.
  The driver turns the supply off at the end of a vibration.
- The vendor partition of the stock system has no vibrator service.

## Next Steps

None.
