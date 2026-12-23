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

## y2slte-modem-*.patch

The S5123 modem (SIM, IMEI, calls, mobile data) for One UI: Samsung's stock `cpif`
driver ported to GMKERNEL 7.2, driven through the GEN4 PCIe host, plus the y2slte device
tree and config. **Builds** (cpif, the GEN4 host, the y2slte DTB). Not booted.

```bash
git clone -b exynos990-mainline-7 https://github.com/edugrepo1-jpg/GMKERNEL && cd GMKERNEL
# 1. the unmodified stock driver and its two headers (At30c/SSM_990v2BYEXTREME @ 50782bcd1df5)
git clone --filter=blob:none --sparse https://github.com/At30c/SSM_990v2BYEXTREME ../stock
git -C ../stock checkout 50782bcd1df5
git -C ../stock sparse-checkout set drivers/soc/samsung/cpif include/linux include/soc/samsung
cp -r ../stock/drivers/soc/samsung/cpif drivers/soc/samsung/
cp ../stock/include/linux/mcu_ipc.h include/linux/
cp ../stock/include/soc/samsung/exynos-modem-ctrl.h include/soc/samsung/
git add -A && git commit -m "soc: samsung: import cpif (S5123 modem interface) from the stock S20 kernel"
# 2. the port, then the device tree and config
git am <HubbleROM>/hubble/kernel/gmkernel/wip/y2slte-modem-1-cpif-port.patch
git am <HubbleROM>/hubble/kernel/gmkernel/wip/y2slte-modem-2-dts.patch
./build.sh -m y2slte -k
```

State and plan: [docs/HANDOFF.md](../../../../docs/HANDOFF.md).
