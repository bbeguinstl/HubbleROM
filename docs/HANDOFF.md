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

## Current task (updated 2026-12-23): telephony and Wi-Fi in the KERNEL (GMKERNEL 7.2 on the y2slte)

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
- Always build with root: `./build.sh -k` (sKernelSU, which Miguel added; the owner said to
  keep it, KernelSU-Next is not needed).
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

Wi-Fi findings (2026-12-20):
- Stock y2s (`arch/arm64/boot/dts/samsung/exynos990-y2s_common.dtsi`, At30c/SSM_990v2BYEXTREME):
  `samsung,brcm-wlan` node, WLAN_EN = gpb0-4, host wake = gpa0-7; Wi-Fi on `&pcie_0`
  (`pcie@133b0000`, `ep-device-type = <EP_BCM_WIFI>`), the same GEN2 root complex GMKERNEL
  already runs for the S20 FE's QCA6390 (`exynos990-r8s.dts`: `&pcie_0` with
  `vpcie-supply = <&wlan_en>`, DMA below 4 GB, `wifi-msi@f7200000`, S2MPU window). The S20
  board (`exynos990-hubble-lte-common.dtsi`) already reserves `wifi-msi@f7200000` but does
  not enable `&pcie_0` yet.
- Stock driver `drivers/net/wireless/broadcom/bcmdhd_101_16` (~221k lines; `CONFIG_BCM4375`,
  `CONFIG_BCMDHD_PCIE`, Exynos glue in `dhd_custom_exynos.c` / `dhd_custom_memprealloc.c`). It
  calls only 6 functions of Samsung's own PCIe host: `exynos_pcie_pm_resume/pm_suspend`,
  `exynos_pcie_register_event/deregister_event`, `exynos_pcie_l1ss_ctrl`,
  `exynos_pcie_register_dump` (+ `exynos_pcie_notify`).
- Approach: keep the Wi-Fi link up from boot like the r8s (WLAN_EN as `vpcie-supply` of
  `&pcie_0`, so the BCM4375 enumerates at boot), turn those 6 calls into a small shim over the
  dwc host (power calls succeed without touching the link), drop WLAN_EN control from the DHD
  glue, keep host wake (gpa0-7) as the OOB interrupt. Then fix the 4.19→7.2 API changes
  (cfg80211 above all).

Work in progress is saved in `hubble/kernel/gmkernel/wip/` (see its README for how to
rebuild the GMKERNEL tree from it): `y2slte-wifi-bcmdhd.patch` = the bcmdhd port so far.

**Owner's priority (2026-12-20): IMEI, SIM, mobile data and the hotspot first** ("é
ultranecessário"). So the modem comes before Wi-Fi; the hotspot needs both.

Modem decision: port stock `cpif` (drivers/soc/samsung/cpif, ~55 files) rather than extend
`s5123-cp`, because One UI's closed `cbd`/`libsec-ril` expect its exact ABI
(`/dev/umts_boot0` with IOCTL_POWER_ON / START_CP_BOOTLOADER / LOAD_CP_IMAGE /
COMPLETE_NORMAL_BOOTUP..., `umts_ipc0/1`, `umts_rfs0`, `rmnet0..7`, PDN ioctls). cpif calls
~20 functions of Samsung's PCIe host (`exynos_pcie_host_v1_poweron/poweroff`,
`exynos_pcie_msi_init_ext`, `exynos_pcie_rc_set_outbound_atu`, `..._chk_link_status`,
`..._l1ss_ctrl`, cpl-timeout helpers...): shim them over GMKERNEL's GEN4 host
(`include/linux/pcie-exynos990-gen4.h`: `exynos990_gen4_link_on/off`) and its iMSI target, using
`drivers/misc/s5123-cp.c` as the reference for how this hardware is driven on 7.2.
`s5123-cp` must be off on One UI boards (both bind PCI 144d:a5a5).

Modem DT/config notes:
- Stock cpif node: `exynos9830-universal9830-cp-s5123-sipc.dtsi` (compatible
  `samsung,exynos-cp`, GPIOs: cp_pwr_on gpm20-0, nreset_n gpm9-0, cp_ps_hold gpm31-0,
  ap2cp_wake gpg1-3, cp2ap_wake gpm30-0, dump_noti gpp8-6, pda_active gpm25-0, phone_active
  gpm28-0; `pci_ch_num = <1>`, `pci_db_addr = <0x14D60000>`, `cpboot_spi_bus_num = <16>`,
  pktproc v2 at CP 0x28000000). **Set `pktproc_use_hw_iocc = <0>`**: s5123-cp found no IOCC
  on 7.2 (CP writes don't snoop AP caches; regions must be write-combined).
- Stock config: EXYNOS_MODEM_IF, SEC_MODEM_S5100, SHM_IPC, BOOT_DEVICE_SPI, LINK_DEVICE_PCIE,
  CP_PKTPROC_V2, CP_BTL, MODEM_IF_QOS, MODEM_IF_NET_GRO, LINK_DEVICE_PCIE_S2MPU,
  LINK_DEVICE_PCIE_GPIO_WA, CP_WRESET_WA, SUSPEND_DURING_VOICE_CALL.

Logs from the owner: `tools/collect-modem-logs.sh stock|gmkernel` (HubbleROM) collects dmesg,
logcat (all + radio), /dev nodes, net, ps, vendor init rc, pci, interrupts. Ask for them; they
hold the IMEI, never commit them.

Plan (in order; tick and commit as you go):
1. [x] Root in builds: `-k` (sKernelSU) as GMKERNEL ships it.
2. [ ] (paused for the modem; in progress: import + shim + glue done, compile fixes next) Wi-Fi: port `bcmdhd_101_16` (BCM4375, PCIe) to 7.2 on the GEN2 dwc root complex of the
   S20 board, with its S2MPU window, WLAN_EN/host-wake GPIOs and reserved memory from the
   stock y2slte DTS. Then hotspot (AP mode through the same driver).
3. [~] (NOW, first) Modem: stock `cpif` ported to 7.2 over the GEN4 host. **Builds**, not
   booted. Saved as `hubble/kernel/gmkernel/wip/y2slte-modem-1-cpif-port.patch` (port + PCIe
   host shim) and `y2slte-modem-2-dts.patch` (`exynos990-hubble-modem.dtsi`, included only by
   the y2slte; `y2slte.config` turns cpif on and `S5123_CP` off). Rebuild recipe in
   `wip/README.md`. What the port changed, and what is still a guess:
   - `cpif/cpif_compat.h` (force-included): old timer/hrtimer/gpio/strncpy APIs,
     `of_get_named_gpio()`, dcache maintenance, dbg_snapshot and ACPM stubs.
   - rx has no GRO (`napi_get_current()` does not exist on mainline): correct, slower. To
     fix, pass the polling napi down from the pktproc/legacy poll functions.
   - `skb->priomark` -> `skb->mark` for the high-priority queue (One UI may not set it).
   - Samsung PCIe host API (`include/linux/exynos-pci-{ctrl,noti}.h`) in
     `pcie-exynos990-gen4.c`: poweron binds the GEN4 host on first call (sets `stage=2`,
     `device_attach`), later calls `link_on`; poweroff `link_off`; set_outbound_atu returns
     -EOPNOTSUPP; L1SS/CTO/affinity are no-ops. **If the link or the boot fails, start
     here** (compare with `drivers/misc/s5123-cp.c`, which works on the r8s).
   - pin config names/pulls translated from the stock dtsi; pcie_1 copied from the r8s.
   - **Source of truth: our fork** https://github.com/bbeguinstl/GMKERNEL-y2slte, branch
     `exynos990-mainline-7` only (owner's rule: everything on the mainline branch, no
     feature branches; merge, never force-push). Modem and the Wi-Fi WIP (CONFIG_BCM4375
     off, does not build yet) are merged there. The `wip/` patches in HubbleROM are a backup and may lag behind.
   - **Audio bootloop warning (owner, 2026-12-20):** Miguel's vendor ABOX port bootloops
     (x1slte: `abox_vdma_init()` -> hard lockup on CPU 3, README.sleepyhead.md b106; b107
     boots without the 32 VDMA platform devices). The modem test build turns the ABOX off
     in `y2slte.config` (commit "modem test build without the vendor ABOX (temporary)");
     revert it once the VDMA probe is fixed. `abox.h` needed two fixes to build with it off.
   - Test build uploaded: `kernel-builds` `gmkernel/y2slte/GMKERNEL-y2slte-dc21c6c-modem-test.zip`.
     Baseline that booted on the y2slte (One UI): `65ad0e5-ramdiskfix`.
   - **Test result (owner, 2026-12-20, build dc21c6c-modem-test): it BOOTS (One UI), but no
     SIM/IMEI/data/Wi-Fi.** Kernel log: the reserved-mem hook and `cp_shmem_probe` work;
     `cpif_probe` parses the DT and inits the modem control, then
     `cpboot_spi_get_device: Can not get bus_num:16` -> `cpif: xxx` -> "probe with driver
     cp_interface failed with error -12". Only AFTER that does `cpboot_spi_probe: bus_num:16`
     run. So **cpif probes before its boot SPI device and gives up instead of deferring**:
     no `/dev/umts_boot0`, so `cbd` (cpboot-daemon) dies in a loop (SIGKILL by init) and RILD
     never connects ("Connect_RILD_Internal: Connection refused").
   - **Failed attempts (reverted, the fork was recreated from upstream):** two other AIs
     unblocked only the SPI step and both kernels bootlooped (`4c8a7718e5`; `ded8b07` =
     `kernel-builds` `...-spi-defer.zip`, **does not boot**). Unblocking that step was right,
     but it exposed the next bugs. Causes found by reading the code (2026-12-23, not yet
     proven on the phone):
     1. The modem regions (f0000000, d0000000, f6200000) are `no-map`, and stock cpif reaches
        them with `phys_to_virt()`: a fault on the first write in `create_link_device()`.
     2. `s51xx_pcie_probe()` took the doorbell from the root port's resource 8. With
        `CONFIG_PCI_IOV` that is not the memory window: a write to a bogus address (SError).
     3. A failed link-up registered the PCI driver twice on the next try; failed probes left
        reboot/PM notifiers and an enabled NAPI on freed memory.
     4. cbd can ask for a kernel panic (`IOCTL_TRIGGER_KERNEL_PANIC`).
   - **Fix (fork commit 839cefbf8f, built, not booted):** early `-EPROBE_DEFER`, every region
     mapped write-combined, pktproc always copies into a normal skb, doorbell through BAR0 as
     `s5123-cp` does, single driver registration, panic ioctl ignored, `CP_WRESET_WA` and
     `PCIE_GPIO_WA` on as in stock.
   - **Safety gate:** `cpif_probe()` does nothing until root writes 1 to
     `/sys/module/modem_main/parameters/start`, so a modem crash cannot bootloop the phone: it
     reboots with the modem off and leaves the log in pstore. Keep the gate until the modem has
     come up several times in a row, then default it to 1. Never remove it to "fix" something.
   - Test: `kernel-builds` `gmkernel/y2slte/GMKERNEL-y2slte-839cefb-modem-gate.zip`, then
     `tools/modem-test.sh` on the PC. It switches the modem on, records dmesg live and
     collects pstore. Next likely failure points: the boot image over SPI, CP2AP_WAKEUP never
     going high (`check_cp_status fail`), then the GEN4 link (`exynos_pcie_host_v1_poweron`).
   - The vendor ABOX audio is still off in this build. Miguel's fix for the bootloop
     (f5558e7299) is in the base now: re-enable it in a separate build.
4. [ ] Owner tests the build (`tools/modem-test.sh`): look for
   `cpif`/`s5100`/`s51xx`/`pcie` in dmesg, `/dev/umts_boot0`, `cbd` in logcat.
5. [ ] Then Wi-Fi (item 2) and the hotspot.

## Owner's pending actions (not yours)

Switch the GitHub default branch to `main`; add Pincula as collaborator; run the first
y2slte build (`docs/BUILDING.md`). (The z3s + y2slte audio PR was merged into GMKERNEL as
`42aa76014`.)
