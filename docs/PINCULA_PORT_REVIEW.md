# Review: Pincula's z3s One UI 9.5 port

Source: https://github.com/PinculaS20/z3s-oneui-port (commit `b286775`, 2026-12-10; the owner
says it is behind the author's latest work). Author: Pincula. Same donor as HubbleROM (S26 Ultra
SM-S948B One UI 9.5), on the Exynos 990, but on the **HyOS990 vendor** (Xiaomi/AOSP based) with
Samsung HALs transplanted back. HubbleROM uses the base's **Samsung vendor**, so the code is not
merged (owner's decision, 2026-12-20); individual fixes are ported, credited to Pincula (and to
ArtisanROM, GPL-3.0, where he took files from it). Its per-build root causes are in
`docs/M1-ZC-SAMSUNG-HALS.md` and `docs/M1-FIRST-BOOT.md` of that repository.

Nothing below is ported or tested in HubbleROM yet. Before porting each item, check whether the
base (which already runs One UI 9 on the Exynos 990) has its own fix.

## Likely needed with any vendor (donor-system bugs)

| His build | Fix | Symptom without it |
|---|---|---|
| zf, deviation #12 | `services.jar` `LockSettingsService.unlockCeStorage`: never pass a Gatekeeper token to vold on first API level <= 30 (the S20 line is 29) | Stuck on "Phone is starting" after the first unlock |
| zg, deviation #13 | donor `libgui`: bufferqueue 1.0 `QueueBufferInput` unflatten steps 1 byte too far (SHA-256 pinned binary patch) | Camera video freezes and saves nothing; screen recording has 0 frames |
| zh, deviation #15 | donor `libgui`: `BLASTBufferQueue::getSurfaceForPixelCopy` uses the local Surface when it holds acquired buffers | See his doc (pixel copy) |
| zg | stock super-night / multi-frame libraries in `/system/lib64` + `public.libraries-camera.samsung.txt` (the S26U gets them from its Qualcomm vendor) | Long shutter delay, no post-processing, Night mode broken |
| ze | `camera-feature` xml for the device (ArtisanROM target, GPL-3.0); floating_feature camera keys from stock | No wide/tele camera IDs, S26U resolutions |
| zk | framework RRO must be listed in `<allowed-system-preload>` | Samsung's PackageManager silently skips the overlay |
| zf/zk | RRO with the device's corner radius and camera cutout (values differ for the y2slte) | Clipped window animations, status-bar chips off the camera hole |
| zf | debloat `AirCommand`, `FactoryAirCommandManager` (no S Pen) | AirCommand crash-loops |
| zi/zh | vendor `etc/passwd`/`group` must define the S26U OEM IDs that system seapp/rc files use (`vendor_secdir` 5050, ...) | Zygote aborts for 11 apps; camera cannot write `/data/sec` |

## Probably HyOS-only (not needed on a Samsung vendor; verify)

Samsung HAL transplant (fingerprint, sysinput, camera, SNAP/EDEN/NPU and their SELinux),
`ro.product.manufacturer=samsung`, the audio HAL source-19 rename, `/vendor/saiv` models.

## Other notes

- He also prepared a y2slte (SM-G985F) build on the HyOS vendor (`M1-20261210ya`, see the y2slte
  section of his doc).
- Open issues he reports: rild crash (`ReqDataRaw` memcpy SEGV), Theme Center crash at boot.
- His repository's own AGENTS.md says to keep it private and never redistribute firmware or images
  built from the donor; it was public when read (2026-12-20).
