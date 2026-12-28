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
The sensors and the reduction of the clock speed work.

## Findings

- The addresses, the clocks, the calibration data, and the temperature limits are those of the stock device tree.
- At 85 °C, the kernel reduces the clock speed of the processor or the GPU.
  At 110 °C, it shuts the tablet down.
- The bootloader leaves a copy of the calibration data in memory.
  The values of the test tablet are plausible.
- The driver did not clear the upper bytes of a calibration value of one byte.
  A patch in `packages/linux-samsung-gta8` corrects this.

- The sensors show 36 °C to 41 °C at idle.
  With full load on all cores for 30 seconds, the highest reading is 95 °C.
  Without load, it is 61 °C after 24 seconds.
- With an emulated temperature of 90 °C, the clock speed of the Cortex-A75 cores decreases from step to step.
- Under load, the clock speed changes often between the maximum and a lower value, and the temperature exceeds 85 °C for a short time.
- The shutdown at 110 °C is not tested.

## Next Steps

1. Make the regulation steadier, so that the temperature stays near 85 °C.
2. Confirm that the readings continue after suspend.
