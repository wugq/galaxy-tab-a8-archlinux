# Processor Temperature

## Hardware

The UMS512 has 12 temperature sensors on three controllers:

| Sensors | Location |
| --- | --- |
| 3 | Cortex-A75 cores |
| 6 | Cortex-A55 cores |
| 1 | Top of the processor |
| 2 | GPU |

The battery has a separate sensor, which works.

## State

The kernel has the driver, `sprd-thermal`, and the device tree describes the sensors.
The result is not tested on the tablet.

## Findings

- The addresses, the clocks, the calibration data, and the temperature limits are those of the stock device tree.
- At 85 °C, the kernel reduces the clock speed of the processor or the GPU.
  At 110 °C, it shuts the tablet down.
- The bootloader leaves a copy of the calibration data in memory.
  The values of the test tablet are plausible.
- The driver did not clear the upper bytes of a calibration value of one byte.
  A patch in `packages/linux-samsung-gta8` corrects this.

## Next Steps

1. Compare the readings at idle and under load.
2. Confirm that the clock speed decreases at 85 °C, with an emulated temperature.
3. Confirm that the readings continue after suspend.
