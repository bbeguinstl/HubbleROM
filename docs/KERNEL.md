# Kernel slot

HubbleROM ships one of these kernels, chosen with `HUBBLE_KERNEL`:

| Mode | What happens |
|---|---|
| `gmkernel` (default on the y2slte) | downloads the device's GMKERNEL 7.2 build from the `kernel-builds` branch (y2slte: booted; z3s: built, never booted), checks its SHA-256 and ships it |
| `gmkernel-src` | clones GMKERNEL (`HUBBLE_GMKERNEL_REPO`, `HUBBLE_GMKERNEL_BRANCH`) into `out/hubble/gmkernel-src`, applies `hubble/kernel/gmkernel/<device>/*.patch` with `git am`, builds with `./build.sh -m <device>` and ships it. For maintainers' kernel changes before they reach GMKERNEL ([DEVICES.md](DEVICES.md#kernel-changes-here-first-then-gmkernel)). `HUBBLE_GMKERNEL_SYNC=false` builds the last fetched tree offline |
| `base` (default on every other device) | the base `extremekrnl` module clones and builds At30c's Exynos 990 kernel (ExtremeKRNL-based, Android 17 backports, KernelSU-Next) |
| `prebuilt` | `hubble/kernel/prebuilt/<TARGET_CODENAME>/{boot,dtbo,dtbo_lte}.img` are shipped as-is |
| `custom` | `HUBBLE_KERNEL_REPO` is cloned into `out/hubble/kernel-src` and built with `HUBBLE_KERNEL_BUILD_CMD` |

For every mode but `base`, `./hubble.sh prepare` disables the base `extremekrnl` module
(it would spend an hour building a kernel that is then replaced).
Implementation: `overlay/platform/exynos990/patches/zz_hubble_kernel/customize.sh`.

## Plugging in the HubbleROM kernel 7.4

```bash
cat >> hubble.local.env << 'EOF'
HUBBLE_KERNEL=custom
HUBBLE_KERNEL_REPO=https://github.com/<owner>/<kernel-tree>
HUBBLE_KERNEL_BRANCH=main
HUBBLE_KERNEL_BUILD_CMD="./build.sh -m y2s -k y -r n"
HUBBLE_KERNEL_OUT=          # relative to the kernel tree; empty = out/y2s
EOF
```

The build command runs inside the kernel tree with `TARGET_CODENAME` exported. Set
`HUBBLE_KERNEL_SYNC=false` to build local, uncommitted changes without `git pull`.

## Contract for any kernel

The zip flashes `boot.img` to `boot`, `dtbo.img` to `dtbo` and, on SM-G985F only,
`dtbo_lte.img` over `dtbo`. A kernel for HubbleROM must:

1. Fit the partition: `boot` is **61865984 bytes** on y2s (base `platform/exynos990/config.sh`).
2. Be a complete `boot.img` (kernel + ramdisk + cmdline) for the S20 bootloader, and keep the
   first-stage fstab compatible with the ROM: **system/product are EROFS**.
3. Meet the Android 17 requirements in [PORTING_NOTES.md](PORTING_NOTES.md#android-17-on-the-s20-kernel-summary)
   (capabilities 38–40, modern BPF, binderfs, EROFS, ...).
4. Keep the Samsung vendor working: the S20+ vendor HALs, Knox-less boot (`kg_drv` absent is
   handled by the base), the display/HWC ABI the base Composer3 bridge talks to.
5. Provide `dtbo.img` (5G) and `dtbo_lte.img` (LTE) built from the same tree, or the device
   keeps a dtbo that may not match.

A pure mainline 7.x kernel does not have Samsung's vendor driver ABI (display, camera, modem,
NPU); GMKERNEL's x1slte config shows the other way: port those drivers into the 7.x tree.

## Candidate: GMKERNEL (Linux 7.2 with Samsung drivers)

[edugrepo1-jpg/GMKERNEL](https://github.com/edugrepo1-jpg/GMKERNEL), branch
`exynos990-mainline-7`, is the owner's Linux **7.2.15** tree for the Exynos 990 (reviewed at
`cb155a6`, 2026-12-19). It has two kinds of board:

- **r8s (S20 FE):** pure mainline for a Debian/GNOME userspace (VibeOS): Panfrost, DRM/KMS,
  ath11k, `s5123-cp`. That alone cannot run One UI.
- **x1slte (S20 LTE):** the same tree plus Samsung's drivers ported to 7.2, so that the
  **One UI vendor** runs on it: Mali kbase r38p1 (matches the vendor blob), the legacy
  DECON fbdev with the S6E3HAB panel (the One UI composer HAL uses fb0), TEEgris and its
  secure UFS transport, `/dev/ssp`, SEC_TS touch, legacy iptables for netd, schedtune compat
  for the 4.19-era cgroups.json (`arch/arm64/configs/x1slte.config`). The owner reports that
  it boots, with display, 120 Hz, suspend, touch, battery and DVFS working.

So the x1slte path is a kernel swap for HubbleROM, not a new vendor. (The first review of this
tree only read the r8s side and got this wrong; [MAINLINE_PLAN.md](MAINLINE_PLAN.md) is not
needed for One UI.)

### y2slte unification

Merged in GMKERNEL `exynos990-mainline-7` on 2026-12-20 as four commits (`f117a5f`..`65ad0e5`),
so no patch is needed any more. It unifies the y2slte with the x1slte
board, since the stock 4.19 trees of the two differ only in a few values:

- `exynos990-x1slte.dts` moves unchanged into `exynos990-hubble-lte-common.dtsi`. The branch
  serves every Exynos 990 device, so this was checked with `make dtbs` before and after: all
  other DTBs and DTBOs (x1slte included) are byte-identical; only the y2slte DTB changes and
  its mainline DTBO is new. (`exynos990-win2_eur_open_00.dtbo` already fails to build upstream.)
- `exynos990-y2slte.dts` sets the S20+ values: hubble2 S6E3HAB panel tables, 69x154 mm,
  `tsp_sec/y79a_y2.bin`, 4500 mAh and its battery/charger/USB NTC tables (from
  `exynos990-y2s_common.dtsi`, `exynos9830-hubbley2_input_common.dtsi`,
  `battery_data_hubbley2_17.dtsi`).
- `y2slte.config`, a mainline DTBO and the manifest entry, like the x1slte. The newer x1slte
  fixes (panel DDI flash over SPI, 120 Hz OSC/mAFPC, USB wakelock, brightness) reach the y2slte
  through the shared dtsi and the regenerated config.
- Two x1slte-only gates also take the y2slte: the camera sensor IDs (same stock IDs; without
  them the camera HAL crashes) and 120 Hz HS in `decon_core.c` (same S6E3HAB modes).

Built: `./build.sh -m y2slte` gives a 47929344-byte `boot.img` (BOOT is 61865984). The memory
map and carve-outs are the x1slte ones. Checked against Samsung's own trees (2026-12-20):
Samsung builds one outer DTB (`build/dtconfigs/exynos9830.cfg`, GMKERNEL `main` at `a9dc6ff`)
for every Exynos 990 board except the r8s; the nine tables in the CI artifact of run
50122297509 have the same hash, and none of the x1s/y2s overlays touches `/reserved-memory` or
`/memory`. The x1slte and y2slte board trees include the same modem file
(`exynos9830-universal9830-cp-s5123-sipc.dtsi`) and add no reservation of their own.

Checked against the phone (2026-12-20): the FDT that an SM-G985F bootloader (model string
"Samsung Y2SLTE EUR OPEN 21") passed to the running kernel, from `/sys/firmware/fdt`. The copy
was cut at 240 of 559 KiB, but `/memory` and `/reserved-memory` come first and are complete.
- RAM: banks `0x80000000+0x3ab00000`, `0xc1200000+0x1ee00000`, `0xe1900000+0x1e700000` and
  `0x880000000-0xa00000000` (7.875 GiB). GMKERNEL lists the same banks and stops at
  `0x9fec00000`, where the bootloader puts `el2_earlymem` (20 MiB).
- Every fixed reservation of the phone (bootloader-added `kaslr`, `el2_code`, `el2_earlymem`;
  el3mon, s2mpu, seclog, modem x3, msi x2, abox, camera, teegris and every debug-snapshot area)
  lies inside a GMKERNEL reservation. GMKERNEL reserves a few more (simple-framebuffer,
  `debug-next`), which only costs RAM. The phone's remaining nodes are dynamic ION/CMA pools of
  the Samsung kernel, not firmware carve-outs.

So the memory map is not a reason for a failed boot.

First boot attempt (2026-12-20, `65ad0e5`, on a HyperOS 4 port): bootloop, 5 s after the
splash. The pstore record (`dmesg-ramoops-0`) shows the kernel came up fine and ran `/init` at
0.74 s; first-stage init then failed to mount `/proc`, `/sys`, `/mnt` and `/debug_ramdisk`
and exited, and the kernel panicked ("Attempted to kill init"). Cause: GMKERNEL's
`build/ramdisk/` holds only `init` and `fstab.exynos990`; git keeps no empty directories, so
the mount points are missing from a fresh clone (a local tree that still has them would boot,
which may be why the x1slte does). A rebuild with `mkdir -p
{debug_ramdisk,dev,metadata,mnt,proc,second_stage_resources,sys,system}` before packing
(`kernel-builds` branch, `-ramdiskfix`) **booted** on 2026-12-20 on an SM-G985F running Artisan
(One UI): `uname` reports `7.2.15-y2slte+`. The fix is commit `9b4d9c1` on the owner's fork
(bbeguinstl/GMKERNEL-y2slte `exynos990-mainline-7`, on top of upstream `e472473`), waiting for
the PR to GMKERNEL.

**Status on One UI (2026-12-20, owner's test on Artisan): treat everything as broken except
display, 120 Hz, touch, battery, suspend and DVFS** (Miguel's x1slte work). Confirmed broken:
IMEI/modem and mobile data, Wi-Fi and hotspot, torch; most other hardware too. Not a y2slte
fault: GMKERNEL's Wi-Fi (ath11k), modem (`s5123-cp`) and torch (`rt8547` LED class) work under
VibeOS's Linux userspace (GMKERNEL README), while One UI's RIL, Wi-Fi HAL and camera HALs expect
Samsung's own driver interfaces. Fixing that is joint kernel + ROM work.

HubbleROM nevertheless defaults to this kernel (`HUBBLE_KERNEL=gmkernel`, owner's decision,
2026-12-20), so the ROM and the kernel are brought up together. `HUBBLE_KERNEL=base` builds a
ROM with the base's Samsung kernel, where the hardware works. `gmkernel` downloads the booted
build from the `kernel-builds` branch (falls back to `gh` if the plain download fails), checks its
SHA-256 and ships its `boot.img` and its dtbo as `dtbo_lte.img` (y2slte only).

Side effect seen on the HyperOS 4 port: after flashing, OrangeFox could not unmount `/vendor`
and later TWRP could not find `/system_root` (HyperOS repacks `super` with its own layout).
The kernel zip writes only `boot` and `dtbo`; the way back was a full stock flash, then TWRP,
Format Data and Artisan.

A test build of `65ad0e5` (TWRP zip, writes boot and dtbo on SM-G985F only; the first build bootloops, the `-ramdiskfix` build boots; see above)
is on the `kernel-builds` branch: `gmkernel/y2slte/GMKERNEL-y2slte-65ad0e5.zip`, with hashes.
Releases cannot be created from the build session, so the branch stands in for one.

To build it through the slot (the zip flashes `dtbo_lte.img` on SM-G985F, so the dtbo is copied
under that name):

```bash
cat >> hubble.local.env << 'END'
HUBBLE_KERNEL=custom
HUBBLE_KERNEL_REPO=https://github.com/edugrepo1-jpg/GMKERNEL
HUBBLE_KERNEL_BRANCH=exynos990-mainline-7
HUBBLE_KERNEL_BUILD_CMD="./build.sh -m y2slte --no-zip && cp build/out/y2slte/dtbo.img build/out/y2slte/dtbo_lte.img"
HUBBLE_KERNEL_OUT=build/out/y2slte
END
```

A relative `HUBBLE_KERNEL_OUT` is inside the kernel tree. Use `HUBBLE_KERNEL_SYNC=false` with a
local clone that has the patch applied until it is merged upstream. Not tested yet.

At install time the user can answer "keep the current kernel" (Vol-) to test a kernel that
was flashed separately.

### z3s (Galaxy S20 Ultra)

Same approach as the y2slte (GMKERNEL fork `bbeguinstl/GMKERNEL-y2slte`, branch
`exynos990-mainline-7`, PR to upstream by the owner): `exynos990-z3s.dts` now sits on the shared
S20 board (`exynos990-hubble-lte-common.dtsi`) with the z3s values from the stock 4.19 tree
(At30c/SSM_990v2BYEXTREME: `exynos990-z3s_common.dtsi`, `exynos9830-hubblez3_input_common.dtsi`,
`battery_data_hubblez3_22.dtsi`, `exynos9830-z3s_camera.dtsi`):

- hubble3 S6E3HAB panel tables (the driver already has them), 71x159 mm;
- touch firmware `tsp_sec/y79a_z3.bin`, AFE base 0x0018;
- 5000 mAh battery and its battery/charger/USB NTC tables;
- camera IDs 56/117/36/55 (HM1, IMX586, 2L3, GH1; ToF 122 not exposed);
- 120 Hz HS like the x1slte/y2slte; `z3s.config` is a copy of `x1slte.config`, so it carries
  every x1slte fix by Miguel (panel DDI flash, OSC/mAFPC, s2idle, battery, USB wakelock, Mali
  devfreq) and his ABOX audio port (bring-up checkpoint: not working yet on the x1slte either).

In the stock tree the z3s uses the same modem (S5123), PMICs, charger and outer DTB as the
x1slte/y2slte; the only other differences are the grip sensor and camera regulators, which the
shared board does not describe.

**RAM:** the S20 Ultra has 12 or 16 GB; the shared board declares the S20's 8 GB, so the kernel
only uses 8 GB (safe, wasteful). Fix: read `/sys/firmware/fdt` from TWRP on a z3s (as was done
for the y2slte) and give the z3s its own memory node and `el2-earlymem`.

Build: `./build.sh -m z3s` (built 2026-12-20 from fork commit `4ed9464`, 13 min on 4 cores; boot.img 49006592 bytes). The zip is on `kernel-builds` as
`gmkernel/z3s/GMKERNEL-z3s-4ed9464.zip`; `HUBBLE_TARGET=z3s HUBBLE_KERNEL=gmkernel` ships it
(dtbo as `dtbo.img`). **Never booted**: whoever tries it first should keep a stock boot/dtbo
backup and collect `/sys/fs/pstore/console-ramoops*` if it bootloops.

