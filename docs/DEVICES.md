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
| Kernel changes (DTS, config, drivers) | `hubble/kernel/gmkernel/<device>/*.patch`, later sent to GMKERNEL: see below |

A fix that every Exynos 990 device needs goes in the shared modules instead, so the other
devices get it too; say so in the device notes.

## Kernel changes: here first, then GMKERNEL

GMKERNEL lives in [edugrepo1-jpg/GMKERNEL](https://github.com/edugrepo1-jpg/GMKERNEL)
(branch `exynos990-mainline-7`), and device maintainers have no write access there. So a
maintainer changes the kernel **here**, as patches, and the owner (with Claude) sends them
to GMKERNEL (owner's decision, 2026-12-20).

### Maintainer: add a kernel patch

1. Clone GMKERNEL, check out `exynos990-mainline-7` and commit your change there with your
   own name and e-mail (`git config user.name` / `user.email`). One topic per commit, with a
   message that says what and why.
2. `git format-patch -o <HubbleROM>/hubble/kernel/gmkernel/<device>/ origin/exynos990-mainline-7`
   (the files are applied in name order, so keep the numbers `format-patch` gives).
3. Build with `HUBBLE_KERNEL=gmkernel-src` (needs the kernel build tools: `./hubble.sh doctor`
   lists them). The build clones GMKERNEL to `out/hubble/gmkernel-src`, applies your
   patches with `git am`, runs `./build.sh -m <device> -k` (root: sKernelSU) and ships `boot.img` and `dtbo`.
   A patch that no longer applies stops the build: rebase it on the new GMKERNEL, or delete
   it if GMKERNEL already has the change.
4. Commit the patches with a line in `docs/devices/<device>.md` (what it fixes, built or
   booted).

Keep the shared S20 board shared: a value that only one device has goes in that device's
`exynos990-<device>.dts`; a fix for every board goes in `exynos990-hubble-lte-common.dtsi` or
the driver; the `<device>.config` files stay copies of `x1slte.config` (change all of them, or
explain why not).

### Owner/Claude: send the patches to GMKERNEL

1. `git am` the patches on `exynos990-mainline-7` of the fork
   [bbeguinstl/GMKERNEL-y2slte](https://github.com/bbeguinstl/GMKERNEL-y2slte) (same branch
   name, no new branches). `git am` keeps the maintainer as the author; add the owner as
   committer and Claude as `Co-Authored-By`, and credit Edu (edugrepo1-jpg, repository, r8s),
   Miguel (miguelbarretoo, x1slte bring-up) and whoever the change builds on.
2. Open a pull request to edugrepo1-jpg/GMKERNEL. Once the Claude GitHub App is installed on
   GMKERNEL, commit there directly.
3. Once merged: build with `./build.sh -m <device>`, put the zip on HubbleROM's
   `kernel-builds` branch (`gmkernel/<device>/`, with `SHA256SUMS` and a README entry saying
   built/booted), point `zz_hubble_kernel` at it (file name and SHA-256), and delete the
   patches from `hubble/kernel/gmkernel/<device>/` in the same commit.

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
