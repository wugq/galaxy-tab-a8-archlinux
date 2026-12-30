# Cameras

## Hardware

Samsung uses several camera modules in this model.
The stock file `/vendor/etc/sensor_config.xml` lists them:

| Camera | Image sensor | I2C address | In the device tree |
| --- | --- | --- | --- |
| Rear, 8 MP | GC08A3 | 0x31 | Yes |
| Rear, 8 MP | HI846 | 0x21 | Yes |
| Rear, 8 MP | GC8034 | 0x37 | Yes |
| Front, 5 MP | HI556 | 0x20 | Yes |
| Front, 5 MP | GC5035 | 0x3f | No |

The tested tablet has the GC8034 and the HI556.

The rear camera has a GT9769 focus driver at address 0x0e.

## State

Both cameras deliver pictures.
Applications need the package `libcamera-gta8` of this repository.
It replaces `libcamera` and `libcamera-ipa` of Arch Linux ARM, and adds the camera interface, the image sensors, and autofocus.

With the packages of this repository, the camera application `plasma-camera-gta8` works with both cameras.
Most results below come from test packages with the same patches.
Both cameras deliver 1280x960 at 30 frames per second for the live picture and for videos.

For a photo, `plasma-camera-gta8` changes to the full size of the image sensor and back.
A rear photo has 3256x2448 pixels and about 3.5 MB.
Eight rear photos in a row were sharp.
The application releases the camera when its window is minimized or the screen is locked, except during a photo or a recording.

The kernel package contains the drivers.
[Patch 0048](../../packages/linux-samsung-gta8/0048-media-i2c-Add-a-driver-for-the-GalaxyCore-GC8034.patch) is the driver of the GC8034.
The measurements come from a test kernel with patches 0042 to 0056:

| Test | Result |
| --- | --- |
| Rear camera, raw | 3264x2448 at 30 frames per second |
| Rear camera with a patched libcamera and the GPU | 1280x960 at 30 frames per second |
| Front camera, raw | 2592x1944 at 30 frames per second |
| Focus | Autofocus works |

Patches 0057 to 0060 are corrections for suspend, for the statistics, and for the focus motor at the end of a capture.
With them, both cameras start and stop several times in a camera application, and lose their power afterwards.
The cases that they correct are not tested.

## Findings

- An access to the analog registers of the CSI receiver stops the bus when the camera clocks are off.
  This stopped the tablet at the first capture.
  The driver now enables the clocks first.
- A reset of the camera interface clears the settings of its IOMMU, so the driver does not reset it as a whole.
- The voltage register of `vddcamio`, `0x1828` of the power management chip, ignores all writes and reads 0.
  The driver takes this for 1.2 V. Both image sensors work with the supply as it is.
- Some captures of the test pattern of the front camera were shifted sideways.
  The cause is not known.
  120 later starts did not show it.
- The display reported `layer FIFO underflow` five times while the camera applications ran.
  The cause is not known.

## Test Program

The package `gta8-cameratest` is not a part of the image.
It shows the live picture of one camera, and these values:

- Sensor, picture size, pictures per second, and the number of lost pictures
- Exposure, gain, and color temperature, as `libcamera` reports them

`libcamera` does not report the lens position.

1. Build the packages on the computer:

   ```
   % tools/build-packages.sh libcamera-gta8 gta8-cameratest
   ```

2. Copy the packages `libcamera-gta8` and `gta8-cameratest` from `build/repo/` to the tablet and install them there:

   ```
   # pacman -U libcamera-gta8-*.pkg.tar.zst gta8-cameratest-*.pkg.tar.zst
   ```

3. Start **Camera Test** in the application list.

The button **Save picture** stores the picture in `~/Pictures`.
The window then shows the stored file and its name until **Back to live picture**.
The live picture of the front camera is mirrored, and the stored one is not.

The camera stops when the window is minimized or closed.
It also stops before a suspend, which is tested only with a simulated signal.

## Next Steps

1. Test that the tablet refuses to suspend during a capture.
2. Find the cause of the `layer FIFO underflow`.
