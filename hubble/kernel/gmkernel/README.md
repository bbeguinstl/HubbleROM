# GMKERNEL patches waiting to go upstream

Kernel changes made by device maintainers, as `git format-patch` files, one folder per
`HUBBLE_TARGET` (`y2slte/`, `z3s/`). `HUBBLE_KERNEL=gmkernel-src` clones
[edugrepo1-jpg/GMKERNEL](https://github.com/edugrepo1-jpg/GMKERNEL) (`exynos990-mainline-7`),
applies the device's patches in name order with `git am` and builds that kernel.

The owner sends them to GMKERNEL with the author kept, then deletes them here once the
`kernel-builds` prebuilt is updated. An empty folder means everything is upstream.

How to make a patch, and the whole flow: [docs/DEVICES.md](../../../docs/DEVICES.md#kernel-changes-here-first-then-gmkernel).
