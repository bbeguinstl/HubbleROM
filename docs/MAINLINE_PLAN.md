# Plan: a mainline vendor for the S20 line

Goal: run Android on the owner's mainline kernel
([GMKERNEL](https://github.com/edugrepo1-jpg/GMKERNEL), Linux 7.2) on the y2slte, with a vendor
built for mainline instead of Samsung's, and later carry a One UI or other system on top.
Status: **plan only, nothing started, and not needed for One UI**: GMKERNEL's x1slte
configuration already runs the One UI vendor on 7.2 with Samsung's drivers ported
([KERNEL.md](KERNEL.md#candidate-gmkernel-linux-72-with-samsung-drivers)). Keep this only for a
non-Samsung system on the pure mainline (r8s-style) stack.
 Written 2026-12-19 after reviewing GMKERNEL at
`cb155a6`.

## Why it is a separate track

One UI's vendor is Samsung's binaries, and they call Samsung's downstream drivers (Mali kbase,
DECON/DPU, the `cbd` modem IPC, the camera and sensor-hub stacks). A mainline kernel offers
other interfaces (Panfrost, DRM/KMS, `s5123-cp`, IIO). So a mainline kernel needs a vendor
built from open parts. No project we know runs Android on a mainline Exynos 990 kernel today.
HyOS990 runs HyperOS on the LineageOS vendor, but that still uses the downstream kernel. This is
new ground, not a port.

The One UI 9.5 build (`HUBBLE_KERNEL=base`) continues on its own and does not wait for this.

## The stack

| Layer | Mainline Android choice | Reference |
|---|---|---|
| Kernel | GMKERNEL + `y2slte.config` + Android configs | GMKERNEL README (r8s state) |
| Graphics | Mesa (Panfrost GLES; no Vulkan for this Valhall), minigbm or Mesa gralloc | GloDroid, AOSP `device/linaro/dragonboard` |
| Display | drm_hwcomposer (Composer3 AIDL) on DRM/KMS | AOSP `external/drm_hwcomposer` |
| Radio | a radio AIDL HAL over `s5123-cp` (Samsung IPC); none exists | VibeOS userspace (modem boot), Replicant libsamsung-ipc (older protocol) |
| Wi-Fi | brcmfmac + `wpa_supplicant` (Broadcom on the S20/S20+) | AOSP generic Wi-Fi HAL |
| Audio | an AIDL audio HAL on ALSA (tinyalsa) for ABOX | GloDroid audio HAL |
| Sensors | an IIO sensors HAL for the BCM4775 hub | AOSP `hardware/interfaces/sensors` IIO examples |
| Power / health | health HAL on the MAX77705 power-supply class | AOSP default health HAL |
| Camera | none (not done in the kernel) | n/a |
| Boot | GMKERNEL's `boot.img` from S-Boot, first-stage fstab on UFS | GMKERNEL `build.sh` |

## Phases

Each phase has one goal that can be tested. Do not start a phase before the previous one passes.

### M0 — kernel boots on the y2slte (kernel work)

- `exynos990-y2slte.dts` beyond the stub: memory map and carve-outs, the S20+ panel and touch,
  the regulators. Take the values from the downstream y2slte device tree; do not guess them.
- `arch/arm64/configs/y2slte.config` (`build.sh` refuses to run without it).
- A display panel driver for the S20+ panel (not in the tree; only the r8s EA8079 is).
- Pass: pstore or USB shows a booted kernel with UFS, display and touch working.

### M1 — Android boots to a shell (vendor skeleton)

- Device tree repo `device/samsung/y2slte-mainline` on an AOSP base (or GloDroid's).
- fstab, init rc, SELinux permissive, the binder/dma-buf/ueventd setup.
- Pass: `adb shell` over USB (configfs FunctionFS is already in the defconfig).

### M2 — graphics (the hard gate)

- Mesa Panfrost with the G77 reported as G57 (as VibeOS does), gralloc, drm_hwcomposer.
- Pass: SurfaceFlinger draws the AOSP launcher at 1440x3200 with no software fallback.
- Risk: Panfrost on the G77 is unofficial, Android needs GLES 3.x and soon Vulkan. If this
  fails, everything after it is moot.

### M3 — daily basics

- Wi-Fi (brcmfmac + firmware for the S20+ chip), audio, sensors, battery/health, vibrator.
- Pass: Wi-Fi browsing, sound, rotation, charging percentage.

### M4 — radio

- Write a radio HAL over `s5123-cp`. This is the biggest piece of new code in the plan.
- Pass: calls and mobile data on a SIM.

### M5 — a system on top

- First AOSP/LineageOS-style system (GSI-compatible vendor).
- Then a foreign system like HyOS990 does: HyperOS or One UI. One UI on a non-Samsung vendor
  needs shims for every `vendor.samsung.hardware.*` service its framework calls; scope it
  after M4, from logcat, not before.

## Constraints to settle before M1

1. **Building AOSP does not fit the owner's PC.** An AOSP tree is ~400 GB and Google asks for
   64 GB RAM; the Ryzen 7 5700U with 12 GB (AGENTS.md rule 6) cannot do it in a reasonable time,
   and the 16 GB second PC barely can. Options: a rented cloud machine for M1+ builds, or a
   GloDroid/AOSP prebuilt base where only the device repo and HALs are built.
2. **Where the work lives.** Kernel changes stay in GMKERNEL. The device/vendor tree gets its
   own repository; HubbleROM keeps this plan and later a `HUBBLE_SOURCE` profile for it.
3. **Firmware blobs** (Wi-Fi, modem image, ABOX, sensor-hub patch) come from the device's own
   partitions at runtime, as VibeOS does, never committed (AGENTS.md rule 7).

## Open questions

- Which S20+ panel and touch IC are on the y2slte? (from the downstream DT)
- Does brcmfmac support the S20+ Wi-Fi chip as is?
- Is the modem the same S5123 with the same IPC as the r8s?
- Base for M1: plain AOSP, GloDroid or LineageOS?
