# Kernel work in progress (not applied by any build)

Patches here are unfinished GMKERNEL work, kept so it is not lost between sessions.
`HUBBLE_KERNEL=gmkernel-src` only applies `hubble/kernel/gmkernel/<device>/*.patch`, never
this folder.

## y2slte-wifi-bcmdhd.patch

Port of Samsung/Broadcom's `bcmdhd_101_16` (BCM4375 Wi-Fi of the S20 family) to GMKERNEL
7.2. Does not build yet. To continue:

```bash
git clone -b exynos990-mainline-7 https://github.com/edugrepo1-jpg/GMKERNEL && cd GMKERNEL
# 1. the unmodified stock driver (At30c/SSM_990v2BYEXTREME @ 50782bcd1df5)
git clone --filter=blob:none --sparse https://github.com/At30c/SSM_990v2BYEXTREME ../stock
git -C ../stock checkout 50782bcd1df5 && git -C ../stock sparse-checkout set drivers/net/wireless/broadcom/bcmdhd_101_16
cp -r ../stock/drivers/net/wireless/broadcom/bcmdhd_101_16 drivers/net/wireless/broadcom/
git add -A && git commit -m "net: wireless: import bcmdhd_101_16 from the stock S20 kernel"
# 2. the port so far
git am --keep-cr <HubbleROM>/hubble/kernel/gmkernel/wip/y2slte-wifi-bcmdhd.patch
```

State and plan: [docs/HANDOFF.md](../../../../docs/HANDOFF.md).
