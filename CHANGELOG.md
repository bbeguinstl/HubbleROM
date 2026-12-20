# Changelog

## Unreleased (0.1.0 "Andromeda")

- Overlay build system on top of At30c/ShitStockModOrSomething (`seventeen`, Android 17).
- Source profiles `s26u` (Galaxy S26 Ultra One UI 9.5 beta) and `base`.
- `hubble.sh`: setup, prepare, import-fw, build, ssi-diff, inspect-source, status, clean.
- QSSI-to-ESSI bridge, kernel slot, extra debloat, volume-key kernel option, zip branding.
- Review fixes: imported firmwares are never re-downloaded (`.hubble_imported` + base patch
  0002), CSC build id parsing for `CSC_OMC_*` names, `ssi-diff`/`inspect-source` no longer
  abort under `set -eu`, the volume-key prompt uses one `getevent` for the whole wait.
- base/ now points to the fork bbeguinstl/HubbleROM-Base (same commit 761303b).
- Kernel slot: a relative `HUBBLE_KERNEL_OUT` is inside the kernel tree; docs/KERNEL.md
  reviews GMKERNEL (mainline 7.2) and how to build it through the slot.
- docs/MAINLINE_PLAN.md: phased plan (M0–M5) for a mainline vendor on GMKERNEL.
- GMKERNEL y2slte unification patch (`hubble/kernel/gmkernel/`); KERNEL.md corrected: the
  x1slte config runs the One UI vendor. Now merged in GMKERNEL `exynos990-mainline-7`
  (`f117a5f`..`65ad0e5`; built, not booted), so the patch was removed.
- Hubble Settings (`zz_hubble_settings`): UN1CA Settings rebranded (logo, banner, icon,
  names; UN1CA mark kept as credit), About phone shows the source device (Galaxy S26 Ultra,
  SM-S948B; `HUBBLE_ABOUT_DEVICE=real` to turn off), artwork in Software information.
  Owner's art in place (logo with light/dark versions, Software information art, icon
  color #1d63ed, README banner). Tested only against a mock SecSettings.
- Setup wizard (`zz_hubble_setupwizard`): "Welcome to HubbleROM" in 88 languages
  (`hubble/setupwizard/welcome.tsv`); string found at build time. Tested only on a mock.
- `./hubble.sh doctor`: checks host, RAM/swap, disk, tools, `base/` and the imported beta
  before a build. `cpio` and `xxd` added to the package list.
- OTA: the base's updater (Software update app) now points at HubbleROM's releases
  (`zz_hubble_ota`); `./hubble.sh ota prepare|upload|publish`. Needs public releases and an
  own signing key before real use (docs/OTA.md).
- Default kernel is now GMKERNEL 7.2 (`HUBBLE_KERNEL=gmkernel`): the booted y2slte build,
  downloaded from `kernel-builds` with a SHA-256 check. On One UI only display, touch, battery,
  suspend and DVFS work. `HUBBLE_KERNEL=base` keeps the base kernel.
- GMKERNEL boots on the y2slte (SM-G985F, Artisan One UI, 2026-12-20) after a ramdisk fix:
  a fresh clone of GMKERNEL packed a ramdisk without mount points and first-stage init
  panicked. Fix on the owner's fork for upstream; test zip on the `kernel-builds` branch.
- `./hubble.sh check` (shellcheck + `tests/run.sh`) and `./hubble.sh all [beta zip]`
  (setup if needed, check, doctor, import-fw, build; stops at the first problem).
- CI (`.github/workflows/checks.yml`): shellcheck and `tests/run.sh` (offline module tests
  on mock APKs) on every push and pull request.
- docs/KERNEL.md: the y2slte memory map matches the x1slte in Samsung's own trees (one outer
  DTB for every non-r8s board; no board reserves memory).
- OTA signing key: `./hubble.sh ota key` creates it outside the repository; `prepare` copies
  it into `work/`, base patch 0003 signs the zips with it and `zz_hubble_ota` puts its
  certificate in `otacerts.zip`. `ota prepare|upload` refuse the test key; `doctor` warns.
- Devices: `docs/DEVICES.md` (maintainers, where device changes go) and `docs/devices/`
  notes; z3s maintained by Pincula. `HUBBLE_KERNEL` defaults to `gmkernel` only on the
  y2slte (`base` elsewhere), the OTA manifest follows the device codename and
  `HUBBLE_OTA_REPO`, the installer options cover the z3s, `doctor` checks the target.
- GMKERNEL for the z3s: the z3s on GMKERNEL's shared S20 board with its own values and the
  x1slte fixes (built, never booted; 8 GB of RAM until its memory map is read).
  `HUBBLE_KERNEL=gmkernel` works on the z3s (dtbo as `dtbo.img`); the default stays `base`.
- `HUBBLE_KERNEL=gmkernel-src`: builds GMKERNEL from source with the device maintainers'
  kernel patches (`hubble/kernel/gmkernel/<device>/`); the owner sends them to GMKERNEL
  afterwards (docs/DEVICES.md). `doctor` checks the kernel build tools.
- Not built or booted yet.
