# Audio

## Hardware

| Part | Connection | Driver |
| --- | --- | --- |
| 4 Awinic AW88266 speaker amplifiers | I2C bus 3, addresses 0x34 to 0x37 | `aw88261` |
| SC2730 codec for headphones and microphones | PMIC | `sc2730-audio-codec` |
| UMS512 digital codec and audio DSP | SoC | `ums9230-digital-codec`, `sprd-vbc-v4`, `sprd-agdsp` |

The amplifiers load `aw882xx_pid_2013_acf.bin`.

## State

The speakers and the microphones work with PulseAudio.
Headphones are not tested.

The period interrupt of the audio DMA controller does not arrive.
PulseAudio uses timers and is not affected.
Programs that use ALSA directly and wait for the interrupt stop with an input/output error.

## Findings

Kernel 7.3.10 crashed when a stopped stream started again.
Two patches fix this:

- `sprd_dma_terminate_all()` frees the running descriptor while its cyclic callback can still be pending.
  The callback then reads freed memory.
  Patch 0024 drops the pending callback first.
- The DMA descriptor is created in `hw_params()`, and the STOP trigger frees it.
  ALSA can start a stream again without `hw_params()`, for example after an underrun.
  The START trigger then submits the freed descriptor.
  Patch 0025 creates the descriptor in `prepare()`.

With the patches, 200 restarts of playback and 50 restarts of recording pass on kernel 7.3.11.

The image uses PulseAudio for audio, as the Nura image of librehat does.

The image sets the speaker amplifiers to -5 dB, in `ucm-HiFi.conf`.
The setting of librehat is -10 dB, which was too quiet for films at full volume.
The amplifier data of Samsung has 0 dB, but the stock system can process the sound before the amplifiers, and Linux does not.
At -5 dB, a film at full volume had no audible distortion.

About the missing interrupt:

- The counter of `sprd_dma` in `/proc/interrupts` stays at 0 during playback, while the DMA position advances at the correct rate.
- The interrupt number 180 is the same as in the stock device tree.

## Next Steps

1. Compare the raw and the masked interrupt status of the DMA controller during playback.
2. Test the headphones and the switch between speakers and headphones.
