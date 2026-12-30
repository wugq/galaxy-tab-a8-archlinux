# GPS on the Unisoc UWE5622

## Hardware

The GNSS receiver is a part of the Unisoc UWE5622 (Marlin3-Lite), the chip for Wi-Fi and Bluetooth.
It receives GPS and BeiDou.

The receiver only measures the signals of the satellites.
PMSYS, a Cortex-M4 coprocessor in the SoC, calculates the position.
Three parts have to run before Linux gets a position:

| Part | Task | Firmware | Connection to Linux |
| --- | --- | --- | --- |
| Receiver in the UWE5622 | Measures the signals | `gnssmodem.bin` | SDIO, for the firmware and the power |
| PMSYS | Calculates the position | `pm_sys.bin`, signed by Samsung | Mailbox and shared memory |
| Trusty, the secure system of the SoC | Verifies and starts PMSYS | In the bootloader partitions | Secure monitor calls |

The measurements go from the receiver to PMSYS over a serial line with 3.25 Mbaud.
Linux has no part in this connection and does not configure its pins.

## State

GPS works with the packages of this repository.
Applications get the position from the location service GeoClue, which starts the receiver on demand.

Results without data about the satellites from the network, with the tablet at a window unless noted:

| Item | Result |
| --- | --- |
| Time to the first position after a start of the tablet | 6 to 7 minutes, 377 and 434 seconds |
| Time to the first position after a new start of PMSYS, tablet upright, one test | 50 seconds |
| Time to a position after a stop and a new start | 40 seconds, with the test modules before the packages |
| Time to a position after a stop of 10 seconds to 15 minutes, tablet not placed for reception, 8 tests | 35 to 312 seconds, median 194 seconds |
| Position during 1 hour at the same place, tablet not moved | Without a gap after the first position, 95% within 9 meters of the mean |
| Satellites | 5 at the first position, later up to 9 of GPS and 6 of BeiDou |
| Signal | 16 to 31 dB-Hz |
| Open of `/dev/gnss0` | 0.6 seconds, 2.7 seconds when Wi-Fi and Bluetooth are off since the start |
| First NMEA sentence | 2 to 4 seconds after the start of the open |
| Suspend with a running receiver | The receiver stops, and starts again after the wake-up |

Until the receiver has a position, GeoClue returns the position from Wi-Fi.
The stock Android system needed 160 seconds for the first position on the same tablet.

## Drivers

The kernel patches 0029 to 0034 and 0038 to 0041 of `linux-samsung-gta8` contain the support:

| Patch | Module | Task |
| --- | --- | --- |
| [0029](../../packages/linux-samsung-gta8/0029-trusty-Add-the-Trusty-drivers-of-Android.patch) | `trusty-core`, `trusty-virtio`, `trusty-ipc` | Connection to Trusty, from the Android sources |
| [0030](../../packages/linux-samsung-gta8/0030-trusty-Add-a-client-for-the-kernelbootcp-service-of-.patch) | `sprd-kernelbootcp` | Requests to verify and start a coprocessor |
| [0031](../../packages/linux-samsung-gta8/0031-remoteproc-sprd-pmsys-Start-the-firmware-through-Tru.patch) | `sprd_pmsys` | Loads the firmware of PMSYS (remoteproc) |
| [0032](../../packages/linux-samsung-gta8/0032-net-wireless-uwe5622-Support-the-GNSS-receiver.patch) | `uwe5622_bsp_sdio` | Loads and calibrates the receiver |
| [0033](../../packages/linux-samsung-gta8/0033-gnss-Add-a-driver-for-the-GNSS-receiver-of-Unisoc.patch) | `gnss-sprd` | Provides `/dev/gnss0` with NMEA 0183 sentences |
| [0034](../../packages/linux-samsung-gta8/0034-arm64-dts-sprd-gta8-Enable-the-GNSS-receiver.patch) | | Device tree |
| [0038](../../packages/linux-samsung-gta8/0038-arm64-dts-sprd-gta8-Keep-the-bus-of-the-sensors-awak.patch) | `pinctrl-single` | Pins of the sensor bus, see [Effect on the sensors](#effect-on-the-sensors) |
| [0039](../../packages/linux-samsung-gta8/0039-rpmsg-sprd-Find-the-channel-of-a-driver-that-is-alre.patch) | `sprd_sipc` | Finds the channel again after a restart of PMSYS |
| [0040](../../packages/linux-samsung-gta8/0040-gnss-sprd-Trace-the-frames-of-PMSYS.patch) | `gnss-sprd` | Traces the frames, see [Trace](#trace) |
| [0041](../../packages/linux-samsung-gta8/0041-gnss-sprd-Accept-assistance-data.patch) | `gnss-sprd` | Accepts data that helps the receiver, see [Assistance](#assistance) |

PMSYS starts when the system starts.
The receiver runs only while `/dev/gnss0` is open.

The location service GeoClue does not open the device.
It connects to the socket `/run/gta8-gnss.sock` while an application asks for the position.
systemd(1) then starts `gta8-gnss@.service`, which copies the data from the device to the socket.
The service ends with the connection, also while the receiver sends nothing.
Only the user `geoclue` has access to the socket, so that applications have to ask GeoClue for the position.

## Firmware

`tools/extract-firmware.sh` takes the files from the stock ROM:

| File in the ROM | File on the tablet | Size in bytes |
| --- | --- | --- |
| `gnssmodem.bin` in `AP` | `gnssmodem.bin` | 596269 |
| `sharkl5pro_cm4.bin` in `BL` | `sprd/gta8/pm_sys.bin` | 2097152 |
| `EXEC_CALIBRATE_qmc6308` in the `vendor` file system in `AP` | `sprd/gta8/pmsys-calibration.bin` | 18256 |

The files on the tablet are in `/usr/lib/firmware`.
The partitions `gnssmodem` and `pm_sys` of the tablet contain the first two files.

## Start of PMSYS

### Memory

| Address | Size | Contents |
| --- | --- | --- |
| `0x00800000` | 124 bytes | Boot code |
| `0x00849000` | 20 KB | Calibration file for the magnetometer, filled with zeros |
| `0x88000000` | 256 KB | Shared memory of the channels, `0x18000000` for PMSYS |
| `0x88040000` | 2 MB | Firmware |

The boot code is the property `sprd,iram-data` of the stock device tree.
Without it, PMSYS leaves the reset and does not answer.

### Registers

| Register | Bits | Meaning |
| --- | --- | --- |
| AON APB `0x008c` | 0 | Reset of PMSYS, 1 holds it |
| AON APB `0x0124` | 0 | Permits the sleep of the bus |
| PMU APB `0x00cc` | 20 | Forces deep sleep, `0x20cc` clears the bits that are written as 1 |
| PMU APB `0x00d4` | 23 to 20 | Sleep state, 0 in deep sleep, 6 when awake |

The AON APB registers are at `0x327d0000`, and the PMU APB registers are at `0x327e0000`.
Linux can set the reset bit.
A write that clears it has no effect, only Trusty can release the reset.

> [!WARNING]
> An access to the memory at `0x00800000` during deep sleep stops the bus.
> The tablet then needs a forced restart.

### Sequence

1. Clear bit 0 of AON APB `0x0124`, write bit 20 to PMU APB `0x20cc`, and wait for the sleep state 6.
   The power domain driver sends PMSYS to deep sleep when Linux starts.
2. Send the request `unlock_ddr` to Trusty.
3. Set the reset bit and wait 50 ms.
4. Write the calibration file, the boot code, and the firmware.
5. Register the channels of the mailbox, so that no message of PMSYS is lost.
6. Send the request `verify_all` to Trusty.
   Trusty checks the signature of the firmware and releases the reset.

PMSYS opens its channels within 0.1 seconds after the last step.

### Effect on the sensors

The stock system reads the motion, light, proximity, and magnetic sensors with PMSYS.
Linux reads them itself, with the controller I2C0 on the same pins.

The bootloader configures these pins to sleep together with PMSYS.
In sleep, the pins neither drive nor sense the lines.
PMSYS sleeps for the first time about 20 milliseconds after its start.
From then on, Linux reads both lines as low, every access to a sensor ends with a timeout, and the tablet cannot suspend.

| Register | Pin | Value of the bootloader | Value for Linux |
| --- | --- | --- | --- |
| `0x3245063c` | Sensor bus | `0x000a1088` | `0x00081088` |
| `0x32450640` | Sensor bus | `0x000a1088` | `0x00081088` |

Bit 17 selects the sleep together with PMSYS, `CM4_SLEEP_MODE` in the pin driver of Linux.
The device tree clears it before the first access to the sensors.
A transfer that starts while the pins sleep blocks the I2C controller until the tablet restarts.

### Requests to Trusty

The requests go to the service `com.android.trusty.kernelbootcp`.
A request has 468 bytes, and all numbers are little-endian:

| Offset | Size | Contents |
| --- | --- | --- |
| `0x000` | 4 | Command: 0 for `verify_all`, 2 for `unlock_ddr` |
| `0x004` | 464 | Table of the firmware images |

The table has a fixed place for each coprocessor.
PMSYS uses these fields, all others are 0:

| Offset in the table | Size | Contents |
| --- | --- | --- |
| `0x150` | 8 | Physical address of the firmware |
| `0x158` | 4 | Size of the firmware |
| `0x15c` | 4 | Size of the memory, the same value |
| `0x160` | 64 | Last 64 bytes of the firmware, the AVB footer with the mark `AVBf` |
| `0x1a0` | 32 | Name `pm_sys` |
| `0x1c0` | 4 | Load type `0x15` |

For `unlock_ddr`, only the load type is set.
After a success, Trusty answers with 4 bytes, the command with bit 0 set.

### Processor cores during a request

The service sleeps for 50 ms during `unlock_ddr`.
Without the following two measures, the answer does not arrive:

- The cores stay on.
  A core that is powered off loses the timer of Trusty.
  The driver requests a CPU latency of 0 for the time of the request.
- Linux calls Trusty again, so that it notices the end of the sleep.
  The stock kernel does this after the interrupt SGI 13.
  The driver sends the call `SMC_SC_NOP` on each core every 10 ms.

## Channels

Linux and PMSYS exchange messages through mailbox 1 and data through ring buffers in the shared memory:

| Channel | Buffers | Size to PMSYS | Size from PMSYS | Use |
| --- | --- | --- | --- | --- |
| 4 | 2 | `0x180` | `0xb00` | Sensors, unused |
| 5 | 1 | 0 | `0x500` | Log of PMSYS |
| 6 | 1 | `0x20` | `0x40` | Control |
| 7 | 1 | `0xc000` | `0x10000` | GNSS, name `data0_gnss` |

The buffers of channel 7 have half of the size of the stock system.
With the full size, the four channels do not fit in the shared memory.

## Start of the Receiver

### Addresses

The driver reaches the memory of the receiver over SDIO:

| Address | Contents |
| --- | --- |
| `0x40a50000` | Firmware, the first 176128 bytes of `gnssmodem.bin` |
| `0x40a8d878` | `0xa5` when the receiver is ready |
| `0x40aabf40` | Chip data, 12 bytes |
| `0x40aabf4c` | Calibration data, 20 bytes, starts with `0x01314520` when it is valid |
| `0x40aabf6c` | `0x12345678` after the start of the firmware |
| `0x40bc8280` | Reset, 1 holds the receiver |

### Two starts

The receiver becomes ready only at the second start:

1. The firmware finds no calibration data at the first start.
   It calibrates the receiver, writes the data to its memory, and stops.
2. The firmware finds the calibration data at the second start and gets ready.

A download of the firmware and a power-off clear the data.
The driver therefore keeps a copy:

1. When Wi-Fi or Bluetooth powers on the chip for the first time, the driver starts the receiver, copies the calibration data, and powers off the receiver.
2. When an application needs the receiver, the driver powers it on, holds the reset, writes the firmware and the calibration data, and releases the reset.
3. When there is no copy yet, the driver starts the receiver twice.
   When the receiver does not get ready, the open of `/dev/gnss0` fails.

The addresses in the original driver of Unisoc, such as `0x40aaff4c` for the calibration data, belong to another chip.

## Data Frames

### Format

Channel 7 carries frames in both directions.
The numbers in the header and the checksums are big-endian:

| Offset | Size | Contents |
| --- | --- | --- |
| 0 | 4 | Start mark `7e 7e 7e 7e` |
| 4 | 1 | Type |
| 5 | 1 | Subtype |
| 6 | 2 | Length *n* of the payload |
| 8 | 2 | Checksum of bytes 0 to 7 |
| 10 | *n* | Payload |
| 10 + *n* | 2 | Checksum of the payload, absent when *n* is 0 |

The checksum is the Internet checksum of RFC 1071.
For example, the wake command is:

```
7e 7e 7e 7e 04 01 00 02 fe ff 01 00 fe ff
```

### Commands to PMSYS

| Frame | Payload | Meaning |
| --- | --- | --- |
| `04/01` | `01 00` | Wake |
| `04/01` | `02 00` | Sleep |
| `01/01` | 4 bytes, little-endian | Satellite systems, `0x13` in the stock configuration |
| `06/0b` | 40 bytes | Time and approximate position |
| `06/0e` | 4 bytes and 124 bytes for each satellite | Orbits of GPS satellites |
| `06/0f` | 4 bytes and 124 bytes for each satellite | Orbits of BeiDou satellites |
| `07/04` | 4 bytes Unix time, little-endian, and 4 bytes of 0 | Start |
| `07/03` | None | Stop |

### Frames from PMSYS

| Frame | Payload | Meaning |
| --- | --- | --- |
| `04/01` | `01 00` or `02 00` | Wake or sleep succeeded |
| `03/0e` | `03` | Wake failed, the receiver is not ready |
| `03/0e` | `02` | Wake failed, PMSYS is awake |
| `03/01` | Text | Version of the firmware, only after the first wake |
| `0c/01` | Text | NMEA sentences GGA, RMC, GSA, GSV, and VTG, once per second |
| `05/01` | Text | Signal level of the radio |
| `05/03` | Text | Log of the firmware |

The driver discards other frames.
The trace shows them.

### Sequence

1. Power on the receiver and send the wake command.
   PMSYS discards every other command before that.
2. Repeat the command after 200 ms when the answer is `03/0e` with `03`.
3. Send the satellite systems and the start command.
   The time in the start command helps to find the satellites.
4. Wait for the first NMEA sentences.
   They come within two seconds after the start command.
   Before that, PMSYS refuses to stop, and the next start can stay without data.
5. Send the stop command, wait 300 ms, and send the sleep command.
6. Wait for the answer and power off the receiver.

The driver stops the receiver before a suspend and starts it again afterwards when the device is open.

> [!NOTE]
> After a start command without a calibrated receiver, PMSYS does not answer any wake or sleep command until the tablet restarts.
> Its log then contains `WRONG STATE`.

## Assistance

Without help, the receiver gets the orbits of the satellites from their signals, which takes long when the signal is weak.
The package `gta8-gnss-assist` gives the orbits, the time, and an approximate position to PMSYS at each start of the receiver.
It is not a part of the image, because it downloads a file from a server on the Internet.
GPS works without it.

Results of one session, tablet indoors with a weak signal, a new start of PMSYS before each test, and a limit of 300 seconds.
The tests with and without assistance alternated:

| | Time to the first position in seconds | Tests with a position |
| --- | --- | --- |
| With assistance | 31, 111, 108, 160, 111, 95 | 6 of 6 |
| Without assistance | 162, none, 67, 138, none, none | 3 of 6 |

The orbits were on the tablet before each of these tests, so the time of the download is not included.

### Installation

1. Build the package on the computer:

   ```
   % tools/build-packages.sh gta8-gnss-assist
   ```

2. Copy `build/repo/gta8-gnss-assist-*.pkg.tar.zst` to the tablet and install it there:

   ```
   # pacman -U gta8-gnss-assist-*.pkg.tar.zst
   ```

The package needs `linux-samsung-gta8` 7.3.11-7 or later.
It works for GeoClue and for the [test program](#test-program).

### Data

| Data | Source |
| --- | --- |
| Orbits of the GPS and BeiDou satellites | Public file of the day of the International GNSS Service, from `igs.bkg.bund.de` |
| Time | Clock of the tablet, after its synchronization |
| Approximate position | Main city of the time zone, from the time zone database on the tablet |

- The download starts only when a program uses GPS, and at most once per hour after a success.
- The file grows during the day in UTC.
  It had 264 KB at 10:28 UTC, and 1.3 MB for a full day.
  After the start of a new day, the file of the day before is necessary too.
- The request is the same for every tablet and contains no position, name, or address of a person.
  The server sees the IP address and the time of the request.
- The approximate position does not leave the tablet.
- The receiver does not wait for the download.
  Without a connection, PMSYS gets the time, the approximate position, and older orbits that are still valid, for up to 2 hours.
- All assistance needs a clock that was synchronized since the start of the tablet.
  After a start without a network, PMSYS gets no assistance, and the receiver works without it.

### Interface

A write to `/dev/gnss0` is one frame: the type, the subtype, and the payload.
The driver adds the rest of the [frame](#format).
It only accepts the frames `06/0b`, `06/0e`, and `06/0f` with the correct length, and only while the receiver runs.
A write has at most 1024 bytes.
Only `root` has access to the device.

| Unit | Task | Access |
| --- | --- | --- |
| `gta8-gnss-fetch.service` | Downloads the orbits | Network, no device |
| `gta8-gnss-assist.service` | Writes the frames | Device, no network |

## Trace

The tracepoint `gnss_sprd:sprd_gnss_frame` shows the frames in both directions.
It is off by default, and only `root` has access to it.

```
# echo 1 > /sys/kernel/tracing/events/gnss_sprd/enable
# cat /sys/kernel/tracing/trace_pipe
```

Each line has the time, the direction `tx` or `rx`, the type and subtype, the length, and the first 1024 bytes of the payload as hexadecimal numbers.

> [!WARNING]
> The trace contains the position.
> Remove it before the publication of a trace.

## Test Program

The package `gta8-gpstest` is not a part of the image.
It shows the state of PMSYS, a list of the satellites, and one of these:

| Tab | Contents |
| --- | --- |
| **Process** | Commands to PMSYS, its answers, and the steps of the start from the firmware log |
| **Firmware log** | All of the log, and the other frames with their type and length |
| **NMEA** | The NMEA sentences |

The button **Pause** stops the output on the screen, and **Restart** starts the receiver again.
A kernel without the tracepoint provides only the NMEA sentences and the satellites.

1. Build the package on the computer:

   ```
   % tools/build-packages.sh gta8-gpstest
   ```

2. Copy `build/repo/gta8-gpstest-*.pkg.tar.zst` to the tablet and install it there:

   ```
   # pacman -U gta8-gpstest-*.pkg.tar.zst
   # systemctl enable --now gta8-gpstest.socket
   ```

3. Start **GPS Test** in the application list.

GeoClue gets no data while the program is open.

> [!WARNING]
> The window shows the position.
> Remove it before the publication of a screenshot.

> [!NOTE]
> While the socket is enabled, every program of a user in the group `wheel` can read the position and the trace without GeoClue.
> The command `systemctl disable --now gta8-gpstest.socket` closes it.

## Other Devices

This support was tested only on one SM-X200.
For another device with a UWE5622 and a UMS512, these parts need a check:

| Part | On another device |
| --- | --- |
| [Data frames](#data-frames) | Probably the same, because they belong to the firmware of PMSYS |
| Addresses in the [receiver](#addresses) | Depend on the chip and its firmware |
| [Memory and registers](#start-of-pmsys) of PMSYS | Compare them with the stock device tree |
| Firmware | From the stock system of that device, because Trusty checks the signature |
| [Pins of the sensors](#effect-on-the-sensors) | Depend on the bootloader |

The UWE5622 is also used with processors of other vendors.
They have no PMSYS, which calculates the position, so the driver `gnss-sprd` does not work there.

## Next Steps

1. Repeat the comparison of the [assistance](#assistance) at a window and on other days.
2. Measure the time to the first position under an open sky.
