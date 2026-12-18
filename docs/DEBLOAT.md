# Debloat

- `HUBBLE_DEBLOAT=light` (default): only the base list (`base/unica/debloat.sh` plus the
  platform/target lists). It already removes Bixby, Facebook stubs, OneDrive, Samsung Pass,
  YourPhone, factory test apps and more.
- `HUBBLE_DEBLOAT=full`: also removes `hubble/debloat/full.list`.

Rules for `full.list`:

1. One `<partition> <path>` per line; missing entries are skipped, so names from several
   One UI versions can coexist.
2. Never list something another component depends on (Auto Blocker/`Rampart`, FotaAgent,
   Galaxy Store if themes are wanted, SmartSwitch for backups).
3. Note in the commit why an app is safe to remove.

Because system/product are EROFS images, debloat happens at build time only: the installer
cannot remove apps.
