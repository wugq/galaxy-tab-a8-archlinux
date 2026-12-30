# Video Decoder of the Unisoc UMS512

## Hardware

The VSP of the UMS512 decodes and encodes video.
It has its own IOMMU, power domain, and clock.

## State

The driver `sprd-vsp` decodes H.264: Constrained Baseline, Main, and High, progressive, with 8 bits and 4:2:0.
The largest size is 1920x1088, or 1088x1920 for portrait video.
It is a stateless V4L2 decoder, so an application needs a program that reads the headers of the stream.
For Firefox and other applications with VA-API, this is the package `libva-driver-samsung-gta8`.
It also sets the defaults of Firefox so that YouTube sends H.264 instead of VP9 or AV1.
A value that is set in `about:config` has priority.

These parts have no support:

- Interlaced video.
- All other codecs, and the encoder.

The kernel package contains the driver, [patch 0074](../../packages/linux-samsung-gta8/0074-media-sprd-Add-a-driver-for-the-VSP-video-decoder.patch).
Patches 0061 to 0073 and 0075 add its power domain, resets, IOMMU, and device tree.
Most results come from a test kernel with the same driver:

| Test | Result |
| --- | --- |
| Pictures of the test clips, compared with FFmpeg | No difference |
| Time for a picture of 1080p, High | 12.3 ms, 16.3 ms with 8 slices |
| 1080p with FFmpeg and VA-API, without a display | 72 pictures per second |
| YouTube in Firefox, 1080p at 30 pictures per second, with the VA-API driver | Smooth, about 12 % CPU load |
| YouTube in Firefox, 1080p at 60 pictures per second | The decoder keeps up, but Firefox drops about one picture in six |
| Six sizes from 144x256 to 854x480 and 720x1280, compared with FFmpeg | No difference |
| Portrait videos of YouTube in Firefox | Work |
| 1080x1920, a clip with strong noise | One or two wrong color values in some pictures, cause not known |
| Suspend | The decoder works after the wake-up, and has no power when idle |

## Findings

- The clock is 307.2 MHz.
  At 256 MHz, FFmpeg decodes 60 pictures of 1080p per second, which leaves no reserve for 1080p60.
- The hardware writes the rows of a picture without a gap.
  The GPU needs a distance of a multiple of 64 bytes.
  For other widths, for example 720 pixels in portrait videos, the VA-API driver copies each picture.
  This takes about 2 ms for 854x480 and 5 ms for 720x1280.
- A reset of the VSP clears the settings of its IOMMU.
  The driver writes them again.
- The hardware keeps the order counts of the pictures in its own data.
  With counts relative to the current picture, it stops at some B pictures.
- At 60 pictures per second, the GPU is the limit.
  It runs at its highest rate and is busy for about 70 % of the time, because Firefox and the desktop each draw every picture.

## Next Steps

1. Give the pictures to the desktop without a copy by Firefox.
2. Measure the power use.
