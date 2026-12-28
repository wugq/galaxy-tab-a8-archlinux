# Cameras

## Hardware

Samsung uses several camera modules in this model.
The stock file `/vendor/etc/sensor_config.xml` lists them:

| Camera | Image sensor | I2C address | In the device tree |
| --- | --- | --- | --- |
| Rear, 8 MP | GC08A3 | 0x31 | Yes |
| Rear, 8 MP | HI846 | 0x21 | Yes |
| Rear, 8 MP | GC8034 | 0x37 | No |
| Front, 5 MP | HI556 | 0x20 | Yes, with the wrong address 0x28 |
| Front, 5 MP | GC5035 | 0x3f | No |

The tested tablet has the GC8034 and the HI556.

## State

The drivers for the camera interface and the image processor load and create 20 video devices.
The device tree does not match the image sensors of the tested tablet, so the cameras do not work.
Test modules found both image sensors, but no picture was captured yet.

## Findings

- The kernel looks for GC08A3, HI846, and HI556 on I2C bus 6 at 0x31, 0x21, and 0x28.
  This fails with error -5, no answer.
- With a client at 0x20, the driver `hi556` finds the front image sensor.
- The rear image sensor answers at 0x37 with the ID of the GC8034, `0x80` and `0x44` in the registers `0xf0` and `0xf1`.
  Linux has no driver for it.
- The voltage register of `vddcamio`, `0x1828` of the power management chip, ignores all writes and reads 0.
  The driver takes this for 1.2 V. Both image sensors work with the supply as it is.
- The first capture from the front image sensor stopped the tablet, which needed a forced restart.
  The cause is not known.
- The `dw9714` focus driver binds at address 0x0c.
  This does not show that the part exists, because the driver does not check it.

## Next Steps

1. Find the cause of the stop during the capture.
2. Correct the address of the HI556 in the device tree.
3. Add a driver for the GC8034.
