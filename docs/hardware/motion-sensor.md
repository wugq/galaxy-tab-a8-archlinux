# Motion Sensor

## Hardware

Samsung uses two motion sensors in this model.
Both are at address 0x69 on the sensor I2C bus:

| Sensor | Chip ID | Driver | Device tree |
| --- | --- | --- | --- |
| Bosch BMI320 | 0x41 | `bmi323_i2c` | `ums512-samsung-gta8.dtb` |
| Bosch BMI220 | 0x26 | `bmi270_i2c` | `ums512-samsung-gta8-bmi220.dtb` |

The tested tablet has the BMI220.

## State

The accelerometer and the gyroscope of the BMI220 give readings.
Automatic rotation is not tested on Arch Linux.

## Findings

- The kernel has no support for the BMI220.
  Patches 0020 to 0023 add it to the `bmi270` driver.
- The BMI220 needs its own initialization data, `bmi220-init-data.fw`.
  The firmware package creates it from the source file of Bosch.
- The tablet can leave the sensor in a state that rejects the initialization data.
  The driver resets the sensor before loading it.
- The mounting matrix comes from the device tree, so that the desktop knows the orientation of the sensor.

## Next Steps

1. Test automatic rotation in all four orientations.
2. Test the sensor after suspend.
