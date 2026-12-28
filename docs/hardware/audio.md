# Audio

## Hardware

| Part | Connection | Driver |
| --- | --- | --- |
| 4 Awinic AW88266 speaker amplifiers | I2C bus 3, addresses 0x34 to 0x37 | `aw88261` |
| SC2730 codec for headphones and microphones | PMIC | `sc2730-audio-codec` |
| UMS512 digital codec and audio DSP | SoC | `ums9230-digital-codec`, `sprd-vbc-v4`, `sprd-agdsp` |

The amplifiers load `aw882xx_pid_2013_acf.bin`.

## State

With kernel 7.3.10, the speakers play, but the kernel crashes when a stopped stream starts again.
Kernel patches 0024 and 0025 fix two causes.
The fix is not tested on the tablet.

## Findings

- `sprd_dma_terminate_all()` frees the running descriptor while its cyclic callback can still be pending.
  The callback then reads freed memory.
  Patch 0024 drops the pending callback first.
- The DMA descriptor is created in `hw_params()`, and the STOP trigger frees it.
  ALSA can start a stream again without `hw_params()`, for example after an underrun.
  The START trigger then submits the freed descriptor.
  Patch 0025 creates the descriptor in `prepare()`.
- PipeWire stops and starts streams often and triggers the crash.
  The image uses PulseAudio for audio, as the Nura image of librehat does.

## Next Steps

1. Play audio on kernel 7.3.11, and stop and start the stream repeatedly.
2. Test the headphones, the switch between speakers and headphones, and the microphones.
