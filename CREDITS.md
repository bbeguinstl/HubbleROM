# Credits

HubbleROM stands on the work of many people. Every project below is used under its own
license; HubbleROM keeps their copyright headers and is GPL-3.0-or-later like UN1CA.
If your work is used here and is missing or wrongly credited, open an issue.

## Build system and base

| Project | Author(s) | What HubbleROM uses |
|---|---|---|
| [UN1CA](https://github.com/salvogiangri/UN1CA) | Salvo Giangreco (salvo_giangri) and the UN1CA maintainers | The whole build system (scripts, mods, patches), through the base below. UN1CA Settings is the base of Hubble Settings (docs/BRANDING.md) |
| [ShitStockModOrSomething](https://github.com/At30c/ShitStockModOrSomething) (`seventeen`) | At30c | `base/` submodule, through the fork [bbeguinstl/HubbleROM-Base](https://github.com/bbeguinstl/HubbleROM-Base): One UI 9 / Android 17 on Exynos 990 (y2s, y2slte, x1s, z3s, c1s, c2s, r8s), Composer3/graphics bridges, Android 17 kernel integration, FotaAgent updater |
| [SSM_990v2BYEXTREME](https://github.com/At30c/SSM_990v2BYEXTREME) | At30c, based on ExtremeKRNL | Exynos 990 kernel built by the base `extremekrnl` module |
| [ExtremeROM](https://github.com/ExtremeXT/ExtremeROM) / ExtremeKRNL | ExtremeXT | Exynos 990 platform support and kernel the base builds on |
| [ArtisanROM](https://github.com/ArtisanROM/ArtisanROM) | Giulia (@Android-Artisan) and contributors | Studied as reference for the Exynos 990 platform (One UI 8.5) |
| [HyOS990](https://github.com/At30c/HyOS990) | At30c and contributors | Studied as reference: Android 17 kernel requirements on the S20+, Qualcomm-to-Exynos porting notes |
| [GMKERNEL](https://github.com/edugrepo1-jpg/GMKERNEL) (`exynos990-mainline-7`) | edugrepo1-jpg (Edu; repository, r8s) and miguelbarretoo (Miguel; x1slte bring-up on One UI, which the y2slte support builds on), on mainline Linux and the Exynos 990 mainline work it builds on | Reviewed as a future kernel (Linux 7.2); not shipped yet, see docs/KERNEL.md |

## Tools pulled by the build system (via base/)

- [Apktool](https://github.com/iBotPeaches/Apktool) — iBotPeaches
- [erofs-utils](https://github.com/sekaiacg/erofs-utils) — sekaiacg / EROFS developers
- [samloader](https://github.com/ananjaser1211/samloader), [samloader-rs](https://github.com/topjohnwu/samloader-rs) — ananjaser1211, topjohnwu
- UN1CA forks of android-tools, img2sdat and signapk — UN1CA

## Integrated features (through UN1CA/base)

KnoxPatch (salvogiangri), BluetoothLibraryPatcher (3arthur6), TrickyStore (5ec1cff),
Hide My Applist (Dr-TSNG), KernelSU-Next and Play Integrity Fix: see the base README.

## Firmware

Samsung firmware (Galaxy S26 Ultra SM-S948B, Galaxy S26+ SM-S947B, Galaxy S20+ SM-G985F)
belongs to Samsung Electronics. HubbleROM does not redistribute it in this repository; the
build reads it from the user's own downloads.

## HubbleROM

- Project owner: bbeguinstl (y2slte maintainer)
- z3s maintainer: Pincula ([@PinculaS20](https://github.com/PinculaS20)), who ported One UI 9.5
  to the z3s first ([z3s-oneui-port](https://github.com/PinculaS20/z3s-oneui-port))
- Build overlay, source profiles, QSSI-to-ESSI bridge, kernel slot and installer options:
  HubbleROM contributors
