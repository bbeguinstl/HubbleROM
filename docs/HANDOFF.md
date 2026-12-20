# Handoff prompt (keep this file current)

Paste everything below the line into another AI assistant (DeepSeek, Gemini, a new Claude
session) to continue the work where it stopped. Updated after every step.

---

You are continuing work on **HubbleROM**, a One UI 9.5 port (Galaxy S26 Ultra beta,
SM-S948B, Snapdragon/QSSI) to the Galaxy S20 family on Exynos 990, first the S20+ 4G
(y2slte, SM-G985F). Repository: https://github.com/bbeguinstl/HubbleROM (default branch
`main`; working branch `claude/trusting-ptolemy-ozjm87`).

## Read first, in this order

1. `AGENTS.md`: project rules, current state and review checklist. Rules you must keep:
   never edit `base/` (use `overlay/`, `hubble/`, `patches/base/`); credit third parties;
   say "built", "booted" or "untested" honestly; no secrets; `shellcheck` on every script
   you touch and `./hubble.sh check` + `./tests/run.sh` before every push.
2. `docs/PORTING_NOTES.md` (QSSI→ESSI bridge, risk areas), `docs/DEVICES.md` (per-device
   maintainers; z3s = Pincula), `docs/KERNEL.md`.
3. The owner speaks Brazilian Portuguese: reply in pt-BR, honest and direct, no flattery.
   Code, comments and docs in English. Owner's PC: Ryzen 7 5700U, 12 GB RAM (keep builds
   within that).

## Commit rules

- Author and committer: `bbeguinstl <263244280+bbeguinstl@users.noreply.github.com>`.
- Commit and push after every step (the owner's connection and sessions are unreliable).
- Update this file (`docs/HANDOFF.md`) in the same commit when the task state changes.

## Current task (2026-12-20): telephony and Wi-Fi in the KERNEL (GMKERNEL 7.2 on the y2slte)

**This is kernel work, not ROM work** (the owner corrected this): on One UI with GMKERNEL
7.2 only display, touch, battery, suspend and DVFS work. Goal: SIM/RIL, mobile data, IMEI,
calls, Wi-Fi and Wi-Fi hotspot on the y2slte (SM-G985F) with the One UI vendor's own
userspace (Samsung `cbd` + `rild`/`libsec-ril`, Samsung Wi-Fi HAL + `bcmdhd` firmware).

Kernel repository: https://github.com/edugrepo1-jpg/GMKERNEL, branch `exynos990-mainline-7`
(Linux 7.2.15). No direct push access: commit on the same branch of the owner's fork
https://github.com/bbeguinstl/GMKERNEL-y2slte and the owner opens a PR (author
`bbeguinstl`, credit Edu = edugrepo1-jpg, repository/r8s, and Miguel = miguelbarretoo,
x1slte bring-up). The shared S20 board is `arch/arm64/boot/dts/exynos/exynos990-hubble-lte-common.dtsi`.
Stock 4.19 reference kernel: https://github.com/At30c/SSM_990v2BYEXTREME.

**Owner's rules for kernel builds:**
- Always build with **KernelSU-Next** ("ksun"). GMKERNEL's `./build.sh -k` currently clones
  sKernelSU (doubledashdot), not KernelSU-Next: switch it to KernelSU-Next
  (https://github.com/KernelSU-Next/KernelSU-Next) or make the repo selectable, and check it
  builds on 7.2.
- Every kernel built with the requested fixes goes to HubbleROM's `kernel-builds` branch
  (`gmkernel/<device>/`, zip + `SHA256SUMS` + README entry saying built/booted) so the owner
  can download it. Build: `./build.sh -m y2slte -k -j 4` (note `-j 4`, not `-j4`).

What GMKERNEL already has (from the S20 FE / VibeOS work, Debian userspace, not One UI):
- `PCI: dwc` root complexes for Exynos 990: GEN2 `pcie@133b0000` (Wi-Fi) and GEN4
  `pcie@13d20000` (modem), with S2MPU windows for device DMA.
- `drivers/misc/s5123-cp.c` (1891 lines): S5123 modem IPC, remote FS, AT port and packet
  data over PCIe, but **booted by VibeOS userspace tools** and used through ModemManager. It
  does not expose Samsung cpif's ABI (`/dev/umts_boot0`, `umts_ipc0`, `umts_rfs0`,
  `rmnet*`, cpif ioctls) that One UI's `cbd`/`rild` need.
- Wi-Fi on the S20 FE is a QCA6390 (ath11k). The S20/S20+/Ultra use a **Broadcom BCM4375**
  (stock driver `bcmdhd_101_16`, `CONFIG_BCM4375`, `CONFIG_BCMDHD_PCIE`,
  `/etc/wifi/bcmdhd_sta.bin`), which mainline brcmfmac does not support, and One UI's Wi-Fi
  HAL expects DHD anyway.
- Stock modem driver: `drivers/soc/samsung/cpif` (`CONFIG_EXYNOS_MODEM_IF`,
  `CONFIG_SEC_MODEM_S5100`, `CONFIG_SHM_IPC`).

Plan (in order; tick and commit as you go):
1. [ ] KernelSU-Next in GMKERNEL's build (above).
2. [ ] Wi-Fi: port `bcmdhd_101_16` (BCM4375, PCIe) to 7.2 on the GEN2 dwc root complex of the
   S20 board, with its S2MPU window, WLAN_EN/host-wake GPIOs and reserved memory from the
   stock y2slte DTS. Then hotspot (AP mode through the same driver).
3. [ ] Modem: give One UI's `cbd`/`rild` the Samsung cpif interface, either by porting stock
   `cpif` on top of the dwc GEN4 root complex or by a cpif-compatible front end on
   `s5123-cp`. Decide after reading both; document the decision.
4. [ ] Build with `-k` (KernelSU-Next), upload to `kernel-builds`, update HubbleROM's pin, and
   tell the owner exactly what to test (logs: `dmesg`, `logcat -b radio`, `ip link`).

Nothing in this task is built or booted yet.

## Owner's pending actions (not yours)

Switch the GitHub default branch to `main`; add Pincula as collaborator; run the first
y2slte build (`docs/BUILDING.md`). (The z3s + y2slte audio PR was merged into GMKERNEL as
`42aa76014`.)
