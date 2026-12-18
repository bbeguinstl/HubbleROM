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
HUBBLE_KERNEL_OUT=          # empty = <tree>/out/y2s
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

At install time the user can answer "keep the current kernel" (Vol-) to test a kernel that
was flashed separately.
