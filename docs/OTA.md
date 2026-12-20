# OTA updates

HubbleROM uses the update system of its base, At30c's ShitStockModOrSomething (UN1CA family):
the stock Samsung **Software update** app (FotaAgent) patched to fetch, download and install
the ROM's own updates, with its normal UI, changelog, Wi-Fi-only option, resume and
automatic install through TWRP. The full description, with every patch, is the base's
`unica/mods/fotaagent/README.md` (in `base/`). Credit: At30c and the UN1CA contributors.

## How it works

1. The app reads a JSON manifest from `ro.unica.ota.manifest` (on first boot, then daily,
   and on "Check for updates") and compares it with `ro.unica.timestamp`.
2. The manifest points to a download descriptor (OMA DD) with size, MD5 and changelog.
3. The app downloads the package (large zips in parts, served as one file by a local proxy),
   checks the MD5 and the signature against `otacerts.zip`.
4. It writes `/cache/recovery/openrecoveryscript` and reboots to TWRP, which installs it.
5. On the next boot it shows success or failure.

Full and incremental packages are supported; `make_rom -i` builds incrementals.

## What HubbleROM changes

- `overlay/unica/mods/zz_hubble_ota`: runs after the base's `fotaagent` module and points
  `ro.unica.ota.manifest` at HubbleROM's releases:
  `https://github.com/bbeguinstl/HubbleROM/releases/latest/download/ota-y2s.json`.
  Without it a HubbleROM phone would follow the base's releases. `HUBBLE_OTA_MANIFEST_URL`
  overrides it (empty disables checks); `HUBBLE_OTA_REPO` changes the repository.
- `./hubble.sh ota prepare|upload|publish <tag>`: the base's `scripts/fota_release.py`, with
  `--repo` set to HubbleROM. `prepare` and `upload` refuse to run without HubbleROM's own key
  (`HUBBLE_OTA_ALLOW_TESTKEY=true` overrides, for tests only).
- Own signing key (see "Signing key" below): `./hubble.sh ota key`, `patches/base/0003` and
  `zz_hubble_ota`.

## Signing key

The app only installs zips signed by a key listed in `otacerts.zip`. The base uses the public
AOSP test key there (anyone could sign a package the phones accept), so HubbleROM has its own:

```bash
./hubble.sh ota key
```

- Creates `hubble_ota.pk8` (RSA 4096, PKCS#8 DER) and `hubble_ota.x509.pem` in
  `~/.hubble/keys` (`HUBBLE_OTA_KEY_DIR` changes it; inside the repository is refused). It
  never replaces an existing key.
- **Back up that folder privately** (a USB stick, a password manager; never GitHub). Phones
  only accept updates signed with the key their build shipped with: with the key lost, every
  user has to flash the next build by hand; with the key leaked, anyone can push an update
  to them.
- On every `./hubble.sh prepare`/`build` the key is copied to `work/security/rom_ota.*`
  (`work/` is not in git). `patches/base/0003` makes the base's zip builders (flashable,
  full OTA, incremental) sign with it, and `zz_hubble_ota` puts its certificate in
  `otacerts.zip` in place of the test key. Without a key everything falls back to the test
  key with a warning, as before.
- Build with the key from the first public build on; a build with the test key cannot take
  updates signed with the HubbleROM key (flash the next one by hand).

## Publishing an update (on the PC, `gh` logged in)

```bash
./hubble.sh build -i
```
```bash
./hubble.sh ota prepare
```
```bash
./hubble.sh ota upload
```
```bash
./hubble.sh ota publish <tag printed by prepare>
```

Write the changelog in `work/changelog.txt` before `prepare` (`# title`, `- item`).
`upload` sends the files as `application/octet-stream`, which the app requires.

## Before the first real OTA (not done yet)

1. ~~Public releases~~: done, the repository is public since 2026-12-20, so phones can
   download release files without a login.
2. ~~Signing~~: done 2026-12-20 (`./hubble.sh ota key`, above). The owner creates the key on
   the PC once and backs it up.
3. **Releases cannot be created from the Claude session** (the proxy refuses), so publishing
   is always done from the PC.

Status: module, commands and key creation tested offline (`tests/run.sh`: key format,
otacerts.zip content); `patches/base/0003` checked to apply on the base. Signing a real zip
with `signapk` and installing an OTA are untested: no HubbleROM build or OTA yet.
