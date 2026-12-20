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

## Current task (2026-12-20): RIL / SIM / telephony HALs / mobile data / IMEI / Wi-Fi hotspot

State: **nothing is built or booted yet**; the owner has not run the first build. So all
work now is preparation from source reading; device logs come later.

Findings so far:

- The base (`base/`, At30c's UN1CA fork, branch `seventeen`) already ships the vendor RIL for
  Exynos 990 (`platform/exynos990/patches/vendor/`: `rild`, `libsec-ril.so`,
  `libril_sem.so`, radio VINTF manifests) and two `telephony-common.jar` smali fixes
  (`platform/exynos990/patches/framework_compat`).
- `unica/patches/product_feature/customize.sh` (base) turns RIL and WLAN features on/off by
  comparing `SOURCE_*` values (source firmware) with `TARGET_*` values (device). Every RIL and
  WLAN key there is a **SEC_PRODUCT_FEATURE** compiled into smali (framework.jar,
  telephony-common.jar, TeleService.apk, semwifi-service.jar, SecSettings.apk, SystemUI.apk),
  not a floating feature, so it is **not** in `floating_feature.xml` and `./hubble.sh
  inspect-source` cannot see it.
- `hubble/sources/s26u.sh` inherits all these values from the S26+ (`unica/configs/essi.sh`:
  `SOURCE_RIL_FEATURES="onebinary entitlement_sa"`, `SOURCE_WLAN_SUPPORT_MOBILEAP_*`, ...).
  The real S26 Ultra values are unknown. A wrong `SOURCE_RIL_FEATURES` makes the
  `replaceall` in TelephonyFeatures.smali miss (RIL features of the S20+ never applied: data,
  IMS, IMEI display can break); a wrong WLAN boolean applies the wrong Enable/Disable patch
  to the hotspot code (or aborts the build).

Plan (in order):

1. [ ] Tool that reads the real product feature values from the decoded S26 Ultra smali and
   writes `out/hubble/source-features-SM-S948B.env`, sourced by `hubble/sources/s26u.sh`.
   Booleans: probe with the base's own Enable/Disable patches (`git apply --check` against
   the decoded smali: the "Disable" patch applies ⇒ source is true). Strings
   (`RIL_FEATURES`, WLAN configs): read the literal from the smali the base patches. Tests in
   `tests/run.sh` with fake smali.
2. [ ] Compare the y2slte `TARGET_*` RIL/WLAN values (`base/target/y2slte/config.sh`) with the
   S20+ stock firmware; document in `docs/devices/y2slte.md`.
3. [ ] QSSI-only telephony pieces (Qualcomm IMS/telephony services in the S26 Ultra system)
   and Exynos-only ones (from the S26+ donor): candidate lists for
   `hubble/ssi/qssi_remove.list` / `essi_import.list`, documented, not applied blindly.
4. [ ] Hotspot: check `SoftapOverlay*`, `semwifi-service.jar` MOBILEAP features vs the S20+
   Wi-Fi chip (BCM4375, no 6 GHz, no 802.11ax hotspot) and the vendor `hostapd`.
5. [ ] After the first boot: logcat/radio log checklist (`logcat -b radio`, `dumpsys
   telephony.registry`, `service call iphonesubinfo 1`, `getprop | grep -i ril`).

## Owner's pending actions (not yours)

Switch the GitHub default branch to `main`; open the PR from bbeguinstl/GMKERNEL-y2slte to
edugrepo1-jpg/GMKERNEL (z3s + y2slte audio, credit Miguel); add Pincula as collaborator; run
the first y2slte build (`docs/BUILDING.md`).
