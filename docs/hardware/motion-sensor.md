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

The BMI220 works, and the screen rotates with the tablet.
The BMI320 is not tested.

See [Boot Settings](../02-installing.md#210-boot-settings) to change the device tree.

## Findings

- Linux 7.3 has no support for the BMI220.
  Patches 0020 to 0023 add it to the `bmi270` driver.
- The BMI220 needs its own initialization data, `bmi220-init-data.fw`.
  The firmware package creates it from the source file of Bosch.
- The tablet can leave the sensor in a state that rejects the initialization data.
  The driver resets the sensor before loading it.
- The mounting matrix comes from the device tree, so that the desktop knows the orientation of the sensor.
- By default, KWin rotates the screen only in tablet mode.
  The image sets automatic rotation to "Always".
- The touchscreen driver reports a key with the number of a mouse button, so udev also took it for a mouse.
  KWin then did not enter tablet mode.
  A rule in `device-samsung-gta8` corrects this.

## Next Steps

1. Test the sensor after suspend.
