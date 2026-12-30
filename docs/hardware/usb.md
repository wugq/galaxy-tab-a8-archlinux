# USB

## Hardware

| Part | Connection | Driver |
| --- | --- | --- |
| USB 2.0 controller | SoC | `musb-sprd` |
| SC2730 USB Type-C and Power Delivery controller | PMIC | `sc27xx-typec-pd` |
| SGM41542 charger, supplies 5 V to USB devices | I2C | `sgm4154x-charger` |

## State

The tablet is a network device for a connected computer.
SSH over this network works, also when the cable is connected during boot.

The host mode works with a hub, and with a Raspberry Pi Pico as a serial port and as a storage device.
The tablet supplies the power, about 0.45 A from the battery with a hub and a Pico.

With a USB Type-C hub that has a port for a charger, the tablet charges and uses the USB devices at the same time.
This is tested with one hub, which was connected to the tablet before the charger was connected to the hub.
The USB devices disconnect for about 7 seconds when the charger is connected.

Wired keyboards, other storage devices, and displays are not tested.

The tablet has no choice of USB modes, such as file transfer.

## Findings

- `gta8-usb-network.service` creates a gadget with one NCM network function.
  `systemd-networkd` gives `usb0` the address 172.16.42.1 and assigns 172.16.42.2 to the computer.
- The gadget has the USB ID 18d1:d001, as on Nura.
  With the ID 1d6b:0103, NetworkManager on the computer uses only a link-local address.
  The hardware database of systemd lists that ID as a server management port.
- With the cable connected during boot, the computer finds the port before the gadget exists and gives up.
  The service sets the USB role to `none` and back to `device`, and the computer finds the tablet.
  A write to `soft_connect` is not enough.

- When a charger is connected, the hub becomes the power source, and the data roles have to change so that the tablet stays the USB host.
  A PD 3.0 source tells with its Rp when the tablet can start a message, and the driver did not follow this value.
  [Patch 0076](../../packages/linux-samsung-gta8/0076-usb-typec-sc27xx_pd-Follow-the-Rp-of-the-source.patch) corrects it, and patch 0077 tells the hub that the tablet supports the change.
- With kernel package 7.3.11-8, a hub that already had its charger only charged the tablet, and its USB devices had no power.
  This order is not tested with the patches.

## Next Steps

1. Connect a hub that already has its charger.
2. Add a choice of USB modes.
