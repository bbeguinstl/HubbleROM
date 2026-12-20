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

- `GMKERNEL-y2slte-4c8a771-modem-spi-defer.zip`: **built, not booted.** Fix for the `dc21c6c-modem-test` log:
  `cpif_probe()` now returns `-EPROBE_DEFER` while the S5100 boot SPI (`spi16.0`) has not
  probed yet, undoing its GPIOs, workqueues and notifiers before the retry, so
  `/dev/umts_boot0` should appear and `cbd`/RIL can start. Also adds the `spi_device_id`
  table for `cpboot_spi` (no more "has no spi_device_id" warning). Source:
  https://github.com/bbeguinstl/GMKERNEL-y2slte/tree/4c8a7718e (branch
  `exynos990-mainline-7`). Built 2026-12-20 with `./build.sh -m y2slte -k -j 4` (sKernelSU);
  the vendor ABOX audio is still **off** (no sound). Logs: `tools/collect-modem-logs.sh gmkernel`
  on the ROM branch (they hold the IMEI: share privately).
- `GMKERNEL-y2slte-dc21c6c-modem-test.zip`: **built, not booted.** Test of the S5123 modem
  (SIM, IMEI, calls, mobile data) for One UI: Samsung's stock `cpif` ported to 7.2 over the
  GEN4 PCIe host. Source: https://github.com/bbeguinstl/GMKERNEL-y2slte/tree/dc21c6c52
  (in branch `exynos990-mainline-7` of our fork, on top of GMKERNEL `42aa76014`). Built 2026-12-20 with
  `./build.sh -m y2slte -k -j 4` (sKernelSU). The vendor ABOX audio is **off** in this build
  (it bootloops the x1slte, README.sleepyhead.md b106), so there is **no sound**; a boot
  failure here points at the modem. Expected if it works: `/dev/umts_boot0`, `umts_ipc0`,
  `rmnet0` and RIL bringing up the SIM. Logs: `tools/collect-modem-logs.sh gmkernel` on the
  ROM branch (they hold the IMEI: share privately).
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

## GMKERNEL z3s (Galaxy S20 Ultra, SM-G988B)

| | |
|---|---|
| File | `gmkernel/z3s/GMKERNEL-z3s-4ed9464.zip` (TWRP/OrangeFox) |
| Kernel | Linux 7.2.15-z3s, GMKERNEL by edugrepo1-jpg and contributors (x1slte work by miguelbarretoo) |
| Source | https://github.com/bbeguinstl/GMKERNEL-y2slte/tree/4ed94641ceacaebd488668260595d6a4bd46387c (branch `exynos990-mainline-7`, pending a pull request to edugrepo1-jpg/GMKERNEL), GPL-2.0 |
| Built | 2026-12-20, `./build.sh -m z3s -j 4`, Ubuntu 24.04, aarch64-linux-gnu-gcc 13.3.0 |
| Status | **Never booted.** The z3s on the shared S20 board with its own panel, touch, battery and camera values and every x1slte fix. Uses only 8 GB of RAM (shared S20 memory map). For One UI (Samsung vendor). Not for HyperOS/AOSP. |

The zip writes `boot` and `dtbo`, only on SM-G988B (it checks the bootloader identity), backs up
both partitions first and puts them back if a write fails to verify. Whoever tests it first:
back up boot and dtbo, and if it bootloops, collect `/sys/fs/pstore/` from TWRP.

