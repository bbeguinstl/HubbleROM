# Roadmap

Legend: ☐ to do · ◐ in progress · ☑ done

## 0.1 — first boot (y2slte)

- ☑ Overlay build system on the Android 17 UN1CA fork (`hubble.sh`)
- ☑ Manual import of the One UI 9.5 beta (Odin, MD5 check)
- ☑ QSSI-to-ESSI bridge module (AUTO mode)
- ☑ Kernel slot (base / prebuilt / custom)
- ☑ Volume-key install option (keep or install the kernel), TWRP and OrangeFox
- ☐ First full build on a real machine (`HUBBLE_SOURCE=base` first, then `s26u`)
- ☐ Verify the `s26u` profile values (`./hubble.sh inspect-source`)
- ☐ First boot of `HUBBLE_SOURCE=base` (validates kernel, installer, branding)
- ☐ First boot of One UI 9.5; curate `hubble/ssi/essi_import.list` from logs

## 0.1-k — kernel first (current priority)

- ☐ Compare the y2slte memory map with the device's `/sys/firmware/fdt` ([KERNEL.md](KERNEL.md#y2slte-unification))
- ☐ Build GMKERNEL with the y2slte patch (`./build.sh -m y2slte`) and boot it on the y2slte
- ☐ Display, touch, battery, DVFS on the y2slte as on the x1slte; pstore logs for every failure
- ☐ Then make it the HubbleROM kernel (`HUBBLE_KERNEL=custom` by default for y2slte)

## 0.2 — daily-driver basics

- ☐ Calls, mobile data, Wi-Fi, Bluetooth, audio, fingerprint, camera
- ☐ HubbleROM OTA through the base FotaAgent updater (own manifest and release key)
- ☐ Private release keys (no test keys in public builds)

## Later

- ◐ z3s: builds through `HUBBLE_TARGET=z3s` (base kernel), maintained by Pincula
  ([docs/DEVICES.md](DEVICES.md)); not built yet.
- ☐ Other S20 targets: y2s (G986B), x1s, x1slte, c1s, c2s, r8s
- ☐ Owner's mainline kernel (GMKERNEL, Linux 7.2) with a mainline vendor: separate track,
  phases M0–M5 in [MAINLINE_PLAN.md](MAINLINE_PLAN.md)
- ☐ Extra debloat review for One UI 9.5 app names ([DEBLOAT.md](DEBLOAT.md))
- ☐ CI that checks `hubble.sh prepare` and the installer transform on every PR
