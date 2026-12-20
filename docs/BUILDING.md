# Building HubbleROM

Tested layout: Ubuntu 24.04+ on bare metal or **WSL2** on Windows. Native Windows and WSL1
are not supported.

## 1. Hardware budget

| Resource | Needed | Notes |
|---|---|---|
| Disk | **~150 GB free** | base ~8 GB, beta zip 12 GB, Odin files ~12 GB, three extracted firmwares (S26 Ultra, S26+, S20+) ~40 GB, build tree and zip ~30 GB. `./hubble.sh clean all` frees everything except the imported firmwares. |
| RAM | 12 GB works | Give WSL2 10 GB and a big swap (below). apktool and the kernel build are the peaks. |
| CPU | any x86-64 | A Ryzen 7 5700U (8C/16T) builds a ROM in roughly 1–2 h after the first run; the first run also builds the tools and the kernel. |

### WSL2 settings (Windows, 12 GB RAM machines)

Create `%UserProfile%\.wslconfig`:

```ini
[wsl2]
memory=10GB
swap=16GB
processors=12
```

Then run `wsl --shutdown` in PowerShell and reopen Ubuntu. Clone into the Linux filesystem
(`~/HubbleROM`), **never** under `/mnt/c`: it is many times slower and breaks permissions.
`hubble.sh` refuses `/mnt/<drive>` paths and CRLF checkouts.

## 2. Packages

```bash
sudo apt update && sudo apt install -y git rsync unzip zip p7zip-full python3 python-is-python3 wget attr ccache clang lld ffmpeg webp libbrotli-dev libbz2-dev libgtest-dev libprotobuf-dev libunwind-dev libpcre2-dev libzstd-dev protobuf-compiler build-essential g++-aarch64-linux-gnu gcc-aarch64-linux-gnu openjdk-17-jdk-headless cargo cpio xxd shellcheck curl bc bison flex libssl-dev libelf-dev
```

```bash
git config --global core.autocrlf false
```

The base also uses `mkbootimg`; if `mkbootimg` is not found during the build, install the
`mkbootimg` package of your distribution or follow the base tree's instructions.

## 3. Fetch and assemble

```bash
git clone https://github.com/bbeguinstl/HubbleROM ~/HubbleROM
```

```bash
cd ~/HubbleROM && ./hubble.sh setup
```

`setup` downloads `base/` (several GB, resumable with `./hubble.sh setup` again) and assembles
`work/`. Large prebuilts are hard-linked, not copied.

## 4. Import the One UI 9.5 beta

The beta is not on Samsung's update servers, so it is imported by hand (the Odin zip, e.g.
`beta3ZZLCs948b.zip`):

```bash
./hubble.sh import-fw ~/Downloads/beta3ZZLCs948b.zip SM-S948B EUX
```

It unpacks the AP/BL/CP/CSC `.tar.md5` files to `out/odin/SM-S948B_EUX/`, checks every MD5
(set `HUBBLE_SKIP_MD5=true` to skip, not recommended) and records the version in
`out/hubble/source-SM-S948B.env`. It also writes `.hubble_imported`, so the build never tries
to re-download that firmware from Samsung (not even with `make_rom --force`; see
`patches/base/0002-download-skip-imported-firmware.patch`). On WSL, a file downloaded in Windows is at
`/mnt/c/Users/<you>/Downloads/...`; importing from there is fine.

The S26+ donor (SM-S947B) and the S20+ firmware (SM-G985F) are stable releases: the build
downloads them from Samsung by itself.

## 5. OTA signing key (once)

```bash
./hubble.sh ota key
```

Creates HubbleROM's update signing key in `~/.hubble/keys`, outside the repository. Back that
folder up privately (never GitHub): phones only accept updates signed with the key their
build shipped with. Without a key the build still works but signs with the public test key
(`doctor` warns). Details: [OTA.md](OTA.md#signing-key).

## 6. Check, then build

The short way: one command does steps 3, 4 and 6 in order and stops at the first problem.

```bash
./hubble.sh all ~/Downloads/beta3ZZLCs948b.zip
```

1. `setup`, only if `base/` is empty.
2. `check`: shellcheck and `tests/run.sh` (overlay XML, artwork, `welcome.tsv`, the Hubble
   modules on mock APKs). A failure here is a bug in the repository, not on your PC.
3. `doctor`: WSL2, RAM/swap, free disk, build tools, `base/`. It changes nothing.
4. `import-fw`, skipped if the beta is already imported (`HUBBLE_REIMPORT=true` imports again).
5. `build`.

Leave the zip out once the beta is imported: `./hubble.sh all`. Run the same command again
after fixing a FAIL; finished steps are quick the second time.

The same steps one by one:

```bash
./hubble.sh check
```

```bash
./hubble.sh doctor
```

Fix every FAIL before building: the first build downloads ~20 GB and runs for hours.

```bash
./hubble.sh build
```

The zip is written to `out/HubbleROM_UNOFFICIAL_<version>_<date>_y2s*.zip`. Logs: `out/*.log`
(one per command). `./hubble.sh build --help` passes `--help` to `make_rom`.

### Useful variants

```bash
HUBBLE_SOURCE=base ./hubble.sh build
```

Builds with the base's One UI 9 (known to boot): use it to check the device, kernel and
installer before chasing One UI 9.5 issues.

```bash
HUBBLE_KERNEL=prebuilt ./hubble.sh build
```

Skips the (slow) kernel build and ships the images in `hubble/kernel/prebuilt/y2s/`.

## 7. After the first extraction

```bash
./hubble.sh inspect-source
```

```bash
./hubble.sh ssi-diff
```

Compare the printed values with `hubble/sources/s26u.sh` and review the ESSI/QSSI file lists
in `out/hubble/ssi-diff/` (see [PORTING_NOTES.md](PORTING_NOTES.md)). Commit what you fix.

## 8. Installing

1. Back up everything. Bootloader unlocked, a recent TWRP or OrangeFox for the y2slte.
2. Format data the first time you come from another ROM (Samsung encryption).
3. Flash the zip. Answer the kernel question with the volume keys.
4. First boot takes several minutes. If it bootloops, collect logs before anything else:
   reboot to recovery and copy `/sys/fs/pstore/console-ramoops*` (kernel log of the failed
   boot) with `adb pull`; if the boot reached Android, `adb logcat -b all -d` while it loops.
   Attach them to the issue together with `work/hubble/assembly.txt`.

## Troubleshooting

| Message | Meaning |
|---|---|
| `base/ is empty` | run `./hubble.sh setup` |
| `patch failed: ...` | the base changed under a HubbleROM patch; see [UPDATING_BASE.md](UPDATING_BASE.md) |
| `donor not extracted` | the S947B download/extraction failed; check the network and rerun |
| `MD5 mismatch` | the beta download is corrupted; download it again |
| Out of memory / build killed | lower `processors=` or raise `swap=` in `.wslconfig` |
