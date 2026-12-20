# HubbleROM — instructions for contributors and AI assistants

Read this file completely before changing anything. It applies to people and to AI
assistants (Claude, Gemini/Antigravity, Copilot, ...). `GEMINI.md` and `CLAUDE.md` point here.

## What the project is

One UI 9.5 beta (Galaxy S26 Ultra, SM-S948B) ported to the Galaxy S20 series (Exynos 990).
First target: S20+ LTE `y2slte` (SM-G985F). Output: a zip flashable in TWRP and OrangeFox.
Owner: bbeguinstl. See [README.md](README.md) for the layout and
[docs/PORTING_NOTES.md](docs/PORTING_NOTES.md) for the technical state.

## Current state (keep this section up to date)

- Build system written and unit-tested with fake inputs (prepare, import-fw, QSSI bridge,
  installer transform). **No real build or boot yet.**
- The owner's kernel GMKERNEL (Linux 7.2 with Samsung drivers ported) runs the One UI vendor on
  the x1slte. The y2slte unification is merged in GMKERNEL `exynos990-mainline-7`
  (`f117a5f`..`65ad0e5`, 2026-12-20). **Booted** on an SM-G985F (Artisan, One UI) on
  2026-12-20 with the ramdisk mount-point fix (merged upstream as `38db4e4`); see [docs/KERNEL.md](docs/KERNEL.md#y2slte-unification). One UI builds
  default to `HUBBLE_KERNEL=gmkernel` since 2026-12-20 (owner's decision; on One UI only display,
  touch, battery, suspend and DVFS work, see docs/KERNEL.md); `base` gives a working kernel. [docs/MAINLINE_PLAN.md](docs/MAINLINE_PLAN.md) is only
  for a non-Samsung system.
- **Owner's priority (2026-12-19): the kernel first.** Bring GMKERNEL up on the y2slte, then
  build HubbleROM, which will ship that 7.2 kernel instead of the base extremekrnl.
- Hubble Settings / About phone branding: `overlay/unica/mods/zz_hubble_settings`, see
  [docs/BRANDING.md](docs/BRANDING.md), and the setup wizard welcome text
  (`zz_hubble_setupwizard`). Owner's art is in place. Both untested on the real APKs.
- GMKERNEL people: Edu (edugrepo1-jpg) owns the repository and works on the r8s; Miguel
  (miguelbarretoo) did the x1slte bring-up that the y2slte support follows. The ramdisk fix is
  upstream (`38db4e4`). Miguel's ABOX audio port (`4892cd8`, 2026-12-20) only builds so far
  (DT nodes pending) and only `x1slte.config` enables it; `y2slte.config` needs the same lines.
- GMKERNEL z3s (2026-12-20): the z3s on the shared S20 board with its own values and the
  x1slte config (fork commits up to `4ed9464`, PR to upstream pending, owner opens it); zip on
  `kernel-builds` (`gmkernel/z3s/`). **Built, never booted**; 8 GB RAM map until a z3s FDT is
  read. HubbleROM: `HUBBLE_TARGET=z3s HUBBLE_KERNEL=gmkernel` (default stays `base`).
- **Kernel changes by device maintainers** (Pincula has no access to GMKERNEL) go into
  HubbleROM as `hubble/kernel/gmkernel/<device>/*.patch`, built with `HUBBLE_KERNEL=gmkernel-src`.
  The owner/Claude then `git am` them to GMKERNEL through the fork, keeping their author, and
  delete them here once the prebuilt is updated (owner's decision, 2026-12-20): see
  [docs/DEVICES.md](docs/DEVICES.md#kernel-changes-here-first-then-gmkernel).
- OTA: own signing key since 2026-12-20 (`./hubble.sh ota key`, kept in `~/.hubble/keys`, never
  in git; `patches/base/0003`); see [docs/OTA.md](docs/OTA.md#signing-key). Signing with the
  real `signapk` is untested.
- GMKERNEL changes go to edugrepo1-jpg/GMKERNEL `exynos990-mainline-7`. Until the Claude GitHub
  App is installed there, they go through the owner's temporary fork bbeguinstl/GMKERNEL-y2slte
  (same branch name) and a pull request; the fork is deleted afterwards. Commits: author the
  owner, Claude as co-author.
- Devices: y2slte (owner) is the main one. **z3s is maintained by Pincula (@PinculaS20) and his own AI
  assistant** (owner's decision, 2026-12-20): this side only keeps the z3s building
  (`HUBBLE_TARGET=z3s`, base kernel) and easy to work on; device findings go in
  `docs/devices/z3s.md`. If you are a device maintainer's assistant, read
  [docs/DEVICES.md](docs/DEVICES.md) and stay inside your device's paths.
- Next steps, in order: [docs/ROADMAP.md](docs/ROADMAP.md) section 0.1.
- Last updated: 2026-12-20.

## Rules

1. **Never edit `base/`.** Change behavior through `overlay/` (same layout as the base),
   HubbleROM modules (`overlay/.../patches/*hubble*`, `overlay/unica/mods/zz_hubble_*`) or,
   as a last resort, a small patch in `patches/base/`. See
   [docs/UPDATING_BASE.md](docs/UPDATING_BASE.md).
2. **Credit everything.** Code, blobs, ideas or docs from another project get an entry in
   [CREDITS.md](CREDITS.md) in the same change, and keep their license headers.
3. **Document in the same change.** Behavior changes update the README/docs, this file's
   "Current state" and [CHANGELOG.md](CHANGELOG.md).
4. **Language:** code, comments, commit messages and `docs/` in English; README and chat
   with the owner in Brazilian Portuguese.
5. **Be honest about testing.** Say "built", "booted" or "untested" explicitly in PRs and
   commit messages. Never claim a feature works on the device without a log or a tester.
6. **Hardware budget.** The owner builds on a Ryzen 7 5700U with 12 GB RAM under WSL2.
   Do not add steps that need more RAM, a discrete GPU or hundreds of extra GB.
7. **No secrets.** Signing keys, tokens and private firmware links never go in the repo.
8. **Shell style:** bash, `set -euo pipefail` in standalone scripts, module scripts follow
   UN1CA style (sourced, use `LOG`/`LOGW`/`ABORT`, `ADD_TO_WORK_DIR`, `DELETE_FROM_WORK_DIR`).
   Run `shellcheck -x` on every script you touch (CI fails on warnings).
9. Work on a branch and open a pull request; the owner merges.

## Map

| Path | Purpose |
|---|---|
| `hubble.sh` | entry point (`./hubble.sh help`) |
| `hubble/sources/` | source firmware profiles (`s26u`, `base`), chosen with `HUBBLE_SOURCE` |
| `hubble/ssi/` | QSSI→ESSI import/remove lists |
| `hubble/kernel/` | prebuilt kernel slot; `gmkernel/<device>/*.patch` = maintainers' kernel patches waiting for GMKERNEL |
| `hubble/installer/` | recovery-side install options and the updater-script transform |
| `hubble/debloat/` | extra debloat list |
| `hubble/setupwizard/` | setup wizard welcome translations |
| `overlay/` | files placed over the base tree in `work/` |
| `patches/base/` | patches applied to base files in `work/` |
| `docs/HANDOFF.md` | ready prompt for another AI to continue the current task; update it with every step |
| `docs/` | building, porting notes, kernel, mainline vendor plan, roadmap, base updates, branding |
| `docs/PINCULA_PORT_REVIEW.md` | fixes from Pincula's z3s One UI 9.5 port worth porting (not ported yet) |
| `docs/DEVICES.md` | devices, maintainers, where device changes go |
| `docs/devices/<device>.md` | per-device notes kept by each maintainer (status, root causes) |
| `overlay/target/<device>/` | per-device files over `base/target/<device>/` |
| `docs/OTA.md` | OTA updates (base's FotaAgent updater pointed at HubbleROM releases) |
| `tests/run.sh` | offline checks (XML, images, welcome.tsv, modules on mock APKs); run by CI |
| `.github/workflows/checks.yml` | CI: `./hubble.sh check` on every push and PR |

## Review checklist (for Gemini/Antigravity or any reviewer)

When asked to review a PR or a file, check and report, citing file:line:

1. Does `./hubble.sh prepare` still work from a clean clone (no edits in `base/`)? Do
   `./hubble.sh check` and the Checks workflow pass? A module change needs a test there.
2. Bash errors: unquoted variables, `set -e` pitfalls in sourced module code, missing
   `|| ABORT`, paths that break with spaces.
3. Does a module assume a file exists in the source firmware that only exists in the S26+
   donor (or the other way around)? QSSI vs ESSI is the main source of bugs here.
4. Installer: is every new edify line valid for TWRP and OrangeFox? Kernel lines must stay
   wrapped by the `kernel != "keep"` condition.
5. Credits, docs and CHANGELOG updated?
6. Anything that needs more than the owner's hardware budget?

Report findings as a list ordered by severity; do not rewrite unrelated code.

## Study tasks open for helpers

- Compare One UI 9 (S947B) and One UI 9.5 (S948B) framework jars for API changes that touch
  base smali patches (`base/unica/patches`, `base/platform/exynos990/patches`).
- Read the base `graphics_aidl` docs and list what One UI 9.5 SurfaceFlinger may need on top.
- Find the One UI 9.5 names of the apps in `hubble/debloat/full.list`.
