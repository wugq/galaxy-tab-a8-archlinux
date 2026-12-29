# Video Decoder

## Hardware

The VSP of the UMS512 decodes and encodes video.
It has its own IOMMU, power domain, and clock.

## State

The driver `sprd-vsp` decodes H.264: Constrained Baseline, Main, and High, progressive, with 8 bits and 4:2:0.
The largest size is 1920x1088, or 1088x1920 for portrait video.
It is a stateless V4L2 decoder, so an application needs a program that reads the headers of the stream.
The image does not contain such a program for browsers yet.

These parts have no support:

- Widths that are not a multiple of 64, for example 854x480.
  The driver refuses them.
- Interlaced video.
- All other codecs, and the encoder.

The kernel package contains the driver.
Most results come from a test kernel with the same driver:

| Test | Result |
| --- | --- |
| Pictures of the test clips, compared with FFmpeg | No difference |
| Time for a picture of 1080p, High | 12.3 ms, 16.3 ms with 8 slices |
| 1080p with FFmpeg and VA-API, without a display | 72 pictures per second |
| YouTube in Firefox, 1080p at 30 pictures per second, with a VA-API driver that is not in this repository | Smooth, about 12 % CPU load |
| YouTube in Firefox, 1080p at 60 pictures per second | The decoder keeps up, but Firefox drops about one picture in six |
| Suspend | The decoder works after the wake-up, and has no power when idle |

## Findings

- The clock is 307.2 MHz.
  At 256 MHz, FFmpeg decodes 60 pictures of 1080p per second, which leaves no reserve for 1080p60.
- The hardware writes the rows of a picture without a gap.
  The GPU needs a distance of a multiple of 64 bytes, which is the reason for the limit of the width.
- A reset of the VSP clears the settings of its IOMMU.
  The driver writes them again.
- The hardware keeps the order counts of the pictures in its own data.
  With counts relative to the current picture, it stops at some B pictures.

- At 60 pictures per second, the GPU is the limit.
  It runs at its highest rate and is busy for about 70 % of the time, because Firefox and the desktop each draw every picture.

## Next Steps

1. Give the pictures to the desktop without a copy by Firefox.
2. Measure the power use.
