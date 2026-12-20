# HubbleROM kernel builds

Test builds of kernels for HubbleROM. This branch has no history in common with the ROM
branches; it only holds flashable files. The repository has no GitHub release for them
because releases cannot be created from the build session.

## GMKERNEL y2slte (Galaxy S20+ 4G, SM-G985F)

| | |
|---|---|
| File | `gmkernel/y2slte/GMKERNEL-y2slte-65ad0e5-ramdiskfix.zip` (TWRP/OrangeFox), use this one |
| Kernel | Linux 7.2.15-y2slte, GMKERNEL by edugrepo1-jpg and contributors |
| Source | https://github.com/edugrepo1-jpg/GMKERNEL/tree/65ad0e5304868f2ea807125979f5ed9dba294a68 (branch `exynos990-mainline-7`), GPL-2.0 |
| Built | 2026-12-20, `./build.sh -m y2slte -j 4`, Ubuntu 24.04, aarch64-linux-gnu-gcc 13.3.0 |
| Status | `-ramdiskfix`: **booted** on an SM-G985F with Artisan (One UI), 2026-12-20. For One UI (Samsung vendor). Not for HyperOS/AOSP. |

### Builds

- `GMKERNEL-y2slte-65ad0e5-ramdiskfix.zip`: same kernel, DTB and DTBO; the ramdisk now has the
  mount points Android's first-stage init needs (`dev proc sys mnt debug_ramdisk metadata
  second_stage_resources system`). Git keeps no empty directories, so GMKERNEL's
  `build/ramdisk/` holds only `init` and `fstab.exynos990`. Built from `65ad0e5` with that
  `mkdir -p` added to `build.sh`.
- `GMKERNEL-y2slte-65ad0e5.zip`: **does not boot.** Tested 2026-12-20 on an SM-G985F (HyperOS 4
  port): the kernel came up and ran `/init` at 0.74 s, then first-stage init failed to mount
  `/proc`, `/sys`, `/mnt` and `/debug_ramdisk` and the kernel panicked ("Attempted to kill
  init"), rebooting after 5 s. Kept for reference.

The zip writes `boot` and `dtbo`, only on SM-G985F (it checks the bootloader identity). It backs
up both partitions first and puts them back if a write fails to verify.

The memory map and carve-outs were checked against the phone's own `/sys/firmware/fdt` and
match (docs/KERNEL.md on the ROM branch). Make a TWRP backup
of Boot and DTBO before flashing, to go back if it does not boot.

Hashes: `gmkernel/y2slte/SHA256SUMS`.
