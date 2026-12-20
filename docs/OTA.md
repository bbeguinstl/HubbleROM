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
  `--repo` set to HubbleROM.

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

1. **The releases must be public.** The phone downloads without a login. HubbleROM is a
   private repository today, so its release files return 404 to the phone. Either make the
   repository public or publish to a separate public repository (`HUBBLE_OTA_REPO=...`,
   then build so the manifest URL follows).
2. **Signing.** The app only installs zips signed by the key in `otacerts.zip`. Outside an
   official build that is the public AOSP test key, so anyone could sign a package the app
   accepts. HubbleROM needs its own key: private key kept off the repository (never commit
   it), certificate in the overlay, and the base's signing step pointed at it. To do.
3. **Releases cannot be created from the Claude session** (the proxy refuses), so publishing
   is always done from the PC.

Status: module and command built and tested offline (`tests/run.sh`); no OTA published or
installed with HubbleROM yet.
