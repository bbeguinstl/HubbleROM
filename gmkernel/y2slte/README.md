# GMKERNEL y2slte test builds

- `GMKERNEL-y2slte-839cefb-modem-gate.zip`: built, not booted. Newest; use this one for the modem test.
- `GMKERNEL-y2slte-ded8b07-spi-defer.zip`: **does not boot** (bootloop, owner's test). Do not flash.
- `GMKERNEL-y2slte-dc21c6c-modem-test.zip`: boots One UI; no modem, no sound.
- `GMKERNEL-y2slte-65ad0e5-ramdiskfix.zip`: boots One UI; baseline without the modem driver.
- `GMKERNEL-y2slte-65ad0e5.zip`: does not boot (missing ramdisk folders).

Details: the README at the top of this branch. Hashes: `SHA256SUMS`.
