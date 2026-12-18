# Porting notes: One UI 9.5 (S26 Ultra, QSSI) to Exynos 990

Status: **design + tooling, not yet built or booted.** Update this file with every finding.

## Layers

| Layer | Comes from | Why |
|---|---|---|
| system / product / system_ext | Galaxy S26 Ultra SM-S948B, One UI 9.5 beta | the ROM's purpose |
| Exynos-only system parts | Galaxy S26+ SM-S947B, One UI 9 (ESSI donor) | the S26 Ultra is Snapdragon; no One UI 9.5 Exynos build was found |
| vendor, odm | Galaxy S20+ SM-G985F stock, adapted by base/ | Samsung HALs that One UI needs |
| kernel | base `extremekrnl` (Android 17 backports) or HubbleROM kernel slot | 4.19 stock kernel cannot run Android 17 (below) |

## QSSI vs ESSI

Samsung builds one system image per SoC family: **QSSI** for Qualcomm, **ESSI** for Exynos.
The framework is the same; the difference is native glue: Exynos display/NPU/camera client
libraries, VINTF fragments, init scripts and permissions that talk to Exynos HALs, plus
Qualcomm-only services in QSSI.

`overlay/platform/exynos990/patches/000_hubble_qssi_to_essi` runs before every other platform
patch and:

1. lists the files of the source system and of the donor system
   (`out/hubble/ssi-diff/{source,donor}.txt`);
2. writes `essi_only.txt` (only in the donor), `essi_only_native.txt` (the libs/bins/VINTF/
   init/permission subset) and `qssi_only.txt` (only in the S26 Ultra);
3. imports `hubble/ssi/essi_import.list` from the donor, or, while that list is empty,
   **AUTO mode**: everything in `essi_only_native.txt`;
4. deletes `hubble/ssi/qssi_remove.list` (empty by default).

AUTO mode is a starting point. It can import libraries whose One UI 9 ABI does not match
the One UI 9.5 framework, and it ignores Exynos-only apps. The curation loop:

1. build once, flash, collect `logcat` / `dmesg`;
2. look for `dlopen failed`, `CANNOT LINK EXECUTABLE`, missing AIDL/HIDL services;
3. move the needed entries from `out/hubble/ssi-diff/essi_only_native.txt` into
   `hubble/ssi/essi_import.list` (and drop the ones that hurt);
4. commit with the evidence (log lines) in the message.

### Known risk areas

- **Display stack**: the base already bridges Composer3 to the stock HWC2 and reads
  `out/fw/SM-S947B_EUX` for graphics contracts. One UI 9.5 SurfaceFlinger may expect newer
  Composer behavior.
- **Camera**: Samsung camera app + `camera_aidl_port`. The S26 Ultra camera app is built for
  Snapdragon camera HAL features; expect the S947B camera app to be needed.
- **NPU / Galaxy AI (eden/ENN)**: Exynos-specific; see the base's `eden` and `enn_compat`.
- **Knox / KG30**: the base disables the KG30 controller (no driver in the S20 kernel).
- **Super group**: the S26 Ultra uses a Qualcomm super layout; only the partition images are
  used, the S20+ layout (`group_basic`) is kept.

## Values to verify in `hubble/sources/s26u.sh`

Run `./hubble.sh inspect-source` after the first extraction and fill this table.

| Value | Assumed | Verified | Source |
|---|---|---|---|
| `SOURCE_PLATFORM_SDK_VERSION` | 37 | ☐ | `ro.build.version.sdk` |
| `SOURCE_PRODUCT_SHIPPING_API_LEVEL` | 36 | ☐ | `ro.product.first_api_level` |
| `SOURCE_BOARD_API_LEVEL` | 202504 (inherited) | ☐ | `ro.board.api_level` |
| `SOURCE_SUPER_GROUP_NAME` | `qti_dynamic_partitions` | ☐ | `os_partitions_metadata.txt` |
| floating_feature values (audio, camera, LCD/HFR, eSE, RIL, WLAN) | inherited from S947B | ☐ | `floating_feature.xml` |

A wrong floating-feature value makes the base patches rewrite the framework for the wrong
device. When in doubt, the S20+ target value is what matters for hardware features.

## Android 17 on the S20+ kernel (summary)

From HyOS990's `docs/kernel-requirements-android17.md` (At30c), which surveyed AOSP main,
HyperOS 17 and the base fork. The stock 4.19 kernel needs at least:

| Requirement | Without it |
|---|---|
| capabilities 38–40 known to the kernel (`CAP_PERFMON`, `CAP_BPF`, `CAP_CHECKPOINT_RESTORE`) | Android 17's Rust zygote aborts sandboxed processes |
| BPF loader: minimum-kernel lock removed in system **and** modern BPF features backported (ringbuf, BTF, bounded loops, ...) | reboot with `bpfloader-failed` |
| binderfs, EROFS (`lz4_0padding`), `CONFIG_NET_ACT_BPF` | boot or mount failures |
| `close_range`, `cgroup.kill`, cgroup v2 `memory_recursiveprot` | slow or degraded |
| vendor FCM level ≥ 5 (S20 vendor declares 4) | VINTF mismatch |

The base already handles these for One UI 9 (Android 17). One UI 9.5 may raise the bar
again: check `netbpfload` and zygote errors first on a bootloop.
