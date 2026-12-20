# HubbleROM kernel builds

Test builds of kernels for HubbleROM. This branch has no history in common with the ROM
branches; it only holds flashable files. The repository has no GitHub release for them
because releases cannot be created from the build session.

## GMKERNEL y2slte (Galaxy S20+ 4G, SM-G985F)

| | |
|---|---|
| File | `gmkernel/y2slte/GMKERNEL-y2slte-65ad0e5.zip` (TWRP/OrangeFox) |
| Kernel | Linux 7.2.15-y2slte, GMKERNEL by edugrepo1-jpg and contributors |
| Source | https://github.com/edugrepo1-jpg/GMKERNEL/tree/65ad0e5304868f2ea807125979f5ed9dba294a68 (branch `exynos990-mainline-7`), GPL-2.0 |
| Built | 2026-12-20, `./build.sh -m y2slte -j 4`, Ubuntu 24.04, aarch64-linux-gnu-gcc 13.3.0 |
| Status | **Built, not booted.** For One UI (Samsung vendor). Not for HyperOS/AOSP. |

The zip writes `boot` and `dtbo`, only on SM-G985F (it checks the bootloader identity). It backs
up both partitions first and puts them back if a write fails to verify.

Before the first boot: the memory map and carve-outs are the x1slte ones; check them against
the phone's own `/sys/firmware/fdt` (see docs/KERNEL.md on the ROM branch). Make a TWRP backup
of Boot and DTBO before flashing, to go back if it does not boot.

Hashes: `gmkernel/y2slte/SHA256SUMS`.
