# Cameras

## Hardware

Samsung uses several camera modules in this model.
The stock file `/vendor/etc/sensor_config.xml` lists them:

| Camera | Image sensor | I2C address | In the device tree |
| --- | --- | --- | --- |
| Rear, 8 MP | GC08A3 | 0x31 | Yes |
| Rear, 8 MP | HI846 | 0x21 | Yes |
| Rear, 8 MP | GC8034 | | No |
| Front, 5 MP | HI556 | 0x28 | Yes |
| Front, 5 MP | GC5035 | | No |

The modules of the tested tablet are not identified.

## State

The drivers for the camera interface and the image processor load and create 20 video devices.
No image sensor is detected, so the cameras do not work.

## Findings

- Reading the chip ID of GC08A3, HI846, and HI556 on I2C bus 6 fails with error -5, no answer.
- The `dw9714` focus driver binds at address 0x0c.
  This does not show that the part exists, because the driver does not check it.
- GC8034 and GC5035 are not in the device tree and are not tested.

## Next Steps

1. Identify the modules with the stock system or its logs.
2. Compare the power supplies, clocks, and reset lines with the stock device tree.
3. Add the missing image sensors to the device tree.
