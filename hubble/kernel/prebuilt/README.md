# Prebuilt kernel slot

Put kernel images here and build with `HUBBLE_KERNEL=prebuilt`:

```
hubble/kernel/prebuilt/<TARGET_CODENAME>/boot.img      (required)
hubble/kernel/prebuilt/<TARGET_CODENAME>/dtbo.img      (5G dtbo, optional)
hubble/kernel/prebuilt/<TARGET_CODENAME>/dtbo_lte.img  (LTE dtbo, optional)
```

`TARGET_CODENAME` is the value in `target/<device>/config.sh`: the S20+ LTE
(`y2slte`) uses `y2s`. Images are not committed (see `.gitignore`); share them
through releases. Requirements for the kernel: [docs/KERNEL.md](../../../docs/KERNEL.md).
