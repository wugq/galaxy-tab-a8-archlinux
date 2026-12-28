# Processor Temperature

## Hardware

The UMS512 has temperature sensors for the processor and the GPU.
The battery has a separate sensor, which works.

## State

Linux does not read the temperature of the processor.
It does not reduce the clock speed when the processor is hot.

## Findings

- `/sys/class/thermal` contains three cooling devices and no thermal zone.
- The `sprd-thermal` driver supports `sprd,ums512-thermal` and is part of the kernel.
  The device tree has no node for it.
- It is unknown whether the firmware protects the processor from overheating.

## Next Steps

1. Take the addresses, the clocks, and the calibration data from the stock device tree.
2. Add the sensors and the thermal zones to the device tree.
3. Compare the readings at idle and under load.
