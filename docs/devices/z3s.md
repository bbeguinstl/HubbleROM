# Galaxy S20 Ultra (SM-G988B, z3s)

**Maintainer:** Pincula ([@PinculaS20](https://github.com/PinculaS20)), with his AI assistant. **Status:** not built with HubbleROM yet.

Build: `HUBBLE_TARGET=z3s ./hubble.sh all <beta zip>` (kernel: base). See
[../DEVICES.md](../DEVICES.md) for where changes go and the rules.

## Kernel

- `base` (default): the base's kernel; the hardware works as on the base ROM.
- `gmkernel` (`HUBBLE_KERNEL=gmkernel`): GMKERNEL 7.2 for the z3s, on the shared S20 board
  with the z3s values and every x1slte fix by Miguel ([../KERNEL.md](../KERNEL.md#z3s-galaxy-s20-ultra)).
  **Built, never booted.** Only 8 GB of RAM are used until someone reads the z3s's
  `/sys/firmware/fdt` from TWRP and sends it (that file fixes the memory map). If it
  bootloops: TWRP, `adb pull /sys/fs/pstore/`, and restore the backed-up boot/dtbo.
- `gmkernel-src` (`HUBBLE_KERNEL=gmkernel-src`): the same kernel built from GMKERNEL's source
  with the patches in `hubble/kernel/gmkernel/z3s/`. Use it to test kernel changes.

## Background

Pincula ported One UI 9.5 (same S26 Ultra donor) to the z3s before HubbleROM, on the HyOS990
vendor with Samsung HALs transplanted back (https://github.com/PinculaS20/z3s-oneui-port;
the public repository is behind his latest work). HubbleROM uses the base's Samsung vendor
instead, so only the system-side fixes carry over. A first reading of that repository is in
[../PINCULA_PORT_REVIEW.md](../PINCULA_PORT_REVIEW.md).

Kernel changes for the z3s: patches in `hubble/kernel/gmkernel/z3s/`, built with
`HUBBLE_KERNEL=gmkernel-src`; the owner then sends them to GMKERNEL:
[../DEVICES.md](../DEVICES.md#kernel-changes-here-first-then-gmkernel).

## What works

Unknown: fill in after the first HubbleROM build.

## Fixes ported to HubbleROM

| Fix | Where | Shared or z3s-only | Tested |
|---|---|---|---|
| (none yet) | | | |

## Open issues

| Issue | Root cause | Notes |
|---|---|---|
| (none recorded yet) | | |
