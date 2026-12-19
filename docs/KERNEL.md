# Kernel slot

HubbleROM ships one of three kernels, chosen with `HUBBLE_KERNEL`:

| Mode | What happens |
|---|---|
| `base` (default) | the base `extremekrnl` module clones and builds At30c's Exynos 990 kernel (ExtremeKRNL-based, Android 17 backports, KernelSU-Next) |
| `prebuilt` | `hubble/kernel/prebuilt/<TARGET_CODENAME>/{boot,dtbo,dtbo_lte}.img` are shipped as-is |
| `custom` | `HUBBLE_KERNEL_REPO` is cloned into `out/hubble/kernel-src` and built with `HUBBLE_KERNEL_BUILD_CMD` |

For `prebuilt` and `custom`, `./hubble.sh prepare` disables the base `extremekrnl` module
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

A mainline-based 7.x kernel will not have Samsung's vendor driver ABI (display, camera, modem,
NPU). Plan the vendor side together with the kernel; HyOS990's move to the LineageOS vendor
is a reference for what that costs.

## Candidate: GMKERNEL (mainline Linux 7.2)

[edugrepo1-jpg/GMKERNEL](https://github.com/edugrepo1-jpg/GMKERNEL), branch
`exynos990-mainline-7`, is the owner's Linux **7.2.15** tree for the Exynos 990 (reviewed at
`cb155a6`, 2026-12-19). What it is today:

- Mainline Linux, developed on the S20 FE (r8s) for a Debian/GNOME userspace (VibeOS):
  Panfrost GPU, DRM/KMS display, ath11k Wi-Fi, `s5123-cp` modem driver, ABOX sound, mainline
  UFS. Its README lists what works on the r8s.
- The y2s/y2slte device trees are 13-line stubs on top of
  `exynos990-hubble-canvas-common.dtsi` (initial bring-up: keys, UFS and USB rails). There is
  no `y2slte.config` fragment yet, which `build.sh` requires.
- Android bits present in `exynos9830_defconfig`: binderfs, EROFS, F2FS, BPF syscall and
  cgroup-BPF, PSI, dm-verity.

**It cannot run One UI as it stands.** One UI's Samsung vendor talks to Samsung's downstream
driver ABI, which a mainline tree does not provide:

| One UI vendor part | Needs | GMKERNEL has |
|---|---|---|
| Graphics (`libGLES_mali`, gralloc) | Mali kbase (`/dev/mali0`) | Panfrost (Mesa only) |
| HWComposer / Composer3 bridge | Samsung DECON/DPU ioctls | DRM/KMS |
| RIL | Samsung `cbd`/`umts_*` IPC devices | `s5123-cp` (ModemManager) |
| Camera, NPU, sensors (SSP), TEEgris | downstream drivers | not done / different stack |

Using it for HubbleROM means pairing it with a vendor built for mainline (Mesa, a DRM
HWComposer, an open RIL), the way HyOS990 moved to the LineageOS vendor; that is a different
ROM, not a kernel swap. Until then One UI builds keep `HUBBLE_KERNEL=base`. That track is
planned in [MAINLINE_PLAN.md](MAINLINE_PLAN.md).

To build it through the slot anyway (for bring-up tests on the y2slte once a `y2slte.config`
exists; the zip flashes `dtbo_lte.img` on SM-G985F, so the dtbo is copied under that name):

```bash
cat >> hubble.local.env << 'EOF'
HUBBLE_KERNEL=custom
HUBBLE_KERNEL_REPO=https://github.com/edugrepo1-jpg/GMKERNEL
HUBBLE_KERNEL_BRANCH=exynos990-mainline-7
HUBBLE_KERNEL_BUILD_CMD="./build.sh -m y2slte --no-zip && cp build/out/y2slte/dtbo.img build/out/y2slte/dtbo_lte.img"
HUBBLE_KERNEL_OUT=build/out/y2slte
EOF
```

A relative `HUBBLE_KERNEL_OUT` is inside the kernel tree. Not tested yet.

At install time the user can answer "keep the current kernel" (Vol-) to test a kernel that
was flashed separately.
