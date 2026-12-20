# Devices and maintainers

HubbleROM builds any Exynos 990 device that the base (`base/target/`) supports. The shared
work (One UI 9.5 port, branding, OTA, installer) lives in `overlay/unica`, `overlay/platform`
and `hubble/`; each device has its own maintainer and its own notes file.

| Device | `HUBBLE_TARGET` | Codename | Maintainer | Kernel default | Status | Notes |
|---|---|---|---|---|---|---|
| Galaxy S20+ 4G (SM-G985F) | `y2slte` | `y2s` | bbeguinstl (@bbeguinstl) | `gmkernel` (7.2) | not built yet | [devices/y2slte.md](devices/y2slte.md) |
| Galaxy S20 Ultra (SM-G988B) | `z3s` | `z3s` | Pincula (@PinculaS20) | `base` (`gmkernel` built, never booted) | not built yet | [devices/z3s.md](devices/z3s.md) |

Other base targets (`c1s`, `c2s`, `r8s`, `x1s`, `y2s`, `m21s`) build the same way but have no
maintainer yet.

## Building another device

```bash
HUBBLE_TARGET=z3s ./hubble.sh all <beta zip>
```

Or put `HUBBLE_TARGET=z3s` in `hubble.local.env`. `HUBBLE_KERNEL` defaults to `gmkernel` only
on the y2slte (the only GMKERNEL build); every other device gets the base kernel. The build
downloads the device's stock firmware from Samsung (the base's `target/<device>/config.sh`).
Signing key, beta import and the rest of [BUILDING.md](BUILDING.md) are the same.

## Where device changes go

Never edit `base/` (AGENTS.md rule 1). For one device:

| What | Where |
|---|---|
| Files of `base/target/<device>/` to add or replace (config, overlays, blobs, camera xml, sff, vintf) | `overlay/target/<device>/` (same layout; copied over the base folder) |
| Installer hooks | `overlay/target/<codename>/installer/` (the base reads `target/$TARGET_CODENAME/installer`; for the y2slte that is `y2s`) |
| A fix to a shared module that only one device needs | a `case "$TARGET_CODENAME"` in that module, with a test in `tests/run.sh` |
| Findings, status, what works, root causes, logs summary | `docs/devices/<device>.md` |
| **Kernel changes** (DTS, config, drivers) | **not here**: GMKERNEL, see below |

A fix that every Exynos 990 device needs goes in the shared modules instead, so the other
devices get it too; say so in the device notes.

## Kernel changes go to GMKERNEL

HubbleROM does not carry kernel source or kernel patches. Every kernel change for a device
(device tree, `<device>.config`, drivers) is committed to GMKERNEL
([edugrepo1-jpg/GMKERNEL](https://github.com/edugrepo1-jpg/GMKERNEL), branch
`exynos990-mainline-7`; owner's decision, 2026-12-20):

1. Commit on `exynos990-mainline-7` of the fork
   [bbeguinstl/GMKERNEL-y2slte](https://github.com/bbeguinstl/GMKERNEL-y2slte) (same branch
   name, no new branches) and open a pull request to edugrepo1-jpg/GMKERNEL. Once the Claude
   GitHub App is installed on GMKERNEL, commit there directly.
2. Keep the shared S20 board shared: a value that only one device has goes in that device's
   `exynos990-<device>.dts`; a fix for every board goes in `exynos990-hubble-lte-common.dtsi`
   or the driver, and the `<device>.config` files stay copies of `x1slte.config`.
3. Build with `./build.sh -m <device>`, put the zip on HubbleROM's `kernel-builds` branch
   (`gmkernel/<device>/`, with `SHA256SUMS` and a README entry saying built/booted), then point
   `zz_hubble_kernel` at it (file name and SHA-256) with a test in `tests/run.sh`.
4. Credit GMKERNEL's people in the commit: Edu (edugrepo1-jpg, repository, r8s), Miguel
   (miguelbarretoo, x1slte bring-up) and whoever the change builds on.

## Rules for device maintainers (and their AI assistants)

- Read [AGENTS.md](../AGENTS.md) first: same rules (no `base/` edits, credits, honest test
  status, no secrets, shellcheck, `./hubble.sh check` before pushing).
- Keep `docs/devices/<device>.md` current: it is how the other maintainers (and their
  assistants) learn what you found. Write root causes, not only "fixed X".
- Stay inside your device's paths unless a change is shared; for shared changes, open a pull
  request and describe the effect on the other devices.
- Credit where fixes come from (other ROMs, ports, people) in `CREDITS.md` and the commit.
- Never commit IMEIs, serials, MAC addresses or logs that contain them; never commit firmware
  or images built from it.

## Reviews

`.github/CODEOWNERS` asks the device maintainer to review pull requests that touch that
device's paths (it takes effect once the maintainer is a collaborator of the repository).
Everything else is reviewed by the owner.

## Known limitations

- **OTA across devices:** every device reads `ota-<codename>.json` from the *latest* release
  of the repository. A release must carry the manifest of every device that is still updated
  (`fota_release.py prepare --merge <old manifest>` keeps entries), otherwise phones of the
  missing devices find no manifest. Until then, publish OTAs for one device at a time and
  say so in the release.
