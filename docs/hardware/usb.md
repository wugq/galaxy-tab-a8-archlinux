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

The host mode for USB devices, for example storage and keyboards, is not tested.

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

## Next Steps

1. Test the host mode with a storage device, a keyboard, and a hub.
2. Add a choice of USB modes.
