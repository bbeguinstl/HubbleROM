# Galaxy S20+ 4G (SM-G985F, y2slte)

**Maintainer:** bbeguinstl. **Status:** not built with HubbleROM yet.

Build: `./hubble.sh all <beta zip>` (the default device). Kernel default: GMKERNEL 7.2
(`gmkernel`): it boots One UI, but only display, 120 Hz, touch, battery, suspend and DVFS work;
see [../KERNEL.md](../KERNEL.md). `HUBBLE_KERNEL=base` gives the base kernel, where the
hardware works.

## What works

Unknown with HubbleROM: fill in after the first build.

## Open issues

| Issue | Root cause | Notes |
|---|---|---|
| IMEI, Wi-Fi, hotspot, torch and most hardware broken with `gmkernel` | GMKERNEL's drivers target VibeOS userspace; One UI's HALs expect Samsung's driver interfaces | Being ported in GMKERNEL (Miguel's ABOX audio port: builds, DT nodes pending, x1slte config only) |
