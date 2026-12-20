#!/usr/bin/env bash
# HubbleROM build entry point.
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# HubbleROM is an overlay on top of a UN1CA-based tree (see base/ and CREDITS.md).
# This script assembles the build tree in work/ (base + overlay + hubble/), imports
# manually downloaded firmwares and runs the UN1CA build system.
#
# Usage: ./hubble.sh <command> [args]   (./hubble.sh help)

set -euo pipefail

HUBBLE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BASE_DIR="$HUBBLE_ROOT/base"
OVERLAY_DIR="$HUBBLE_ROOT/overlay"
HUBBLE_DIR="$HUBBLE_ROOT/hubble"
WORK_TREE="$HUBBLE_ROOT/work"
OUT_ROOT="$HUBBLE_ROOT/out"
HUBBLE_OUT="$OUT_ROOT/hubble"
LOCAL_ENV="$HUBBLE_ROOT/hubble.local.env"

# Defaults; hubble.local.env (gitignored) and the environment override them.
HUBBLE_TARGET="${HUBBLE_TARGET:-}"
HUBBLE_SOURCE="${HUBBLE_SOURCE:-}"
HUBBLE_KERNEL="${HUBBLE_KERNEL:-}"
HUBBLE_DEBLOAT="${HUBBLE_DEBLOAT:-}"
HUBBLE_ABOUT_DEVICE="${HUBBLE_ABOUT_DEVICE:-}"
if [ -f "$LOCAL_ENV" ]; then
    # shellcheck disable=SC1090
    source "$LOCAL_ENV"
fi
HUBBLE_TARGET="${HUBBLE_TARGET:-y2slte}"
HUBBLE_SOURCE="${HUBBLE_SOURCE:-s26u}"
# GMKERNEL only has a y2slte build so far; every other device keeps the base kernel.
if [ -z "$HUBBLE_KERNEL" ]; then
    if [ "$HUBBLE_TARGET" = "y2slte" ]; then HUBBLE_KERNEL=gmkernel; else HUBBLE_KERNEL=base; fi
fi
HUBBLE_DEBLOAT="${HUBBLE_DEBLOAT:-light}"
HUBBLE_ABOUT_DEVICE="${HUBBLE_ABOUT_DEVICE:-source}"
export HUBBLE_ROOT HUBBLE_TARGET HUBBLE_SOURCE HUBBLE_KERNEL HUBBLE_DEBLOAT HUBBLE_ABOUT_DEVICE
# Optional About phone overrides (zz_hubble_settings); empty = source profile.
export HUBBLE_ABOUT_NAME="${HUBBLE_ABOUT_NAME:-}" HUBBLE_ABOUT_MODEL="${HUBBLE_ABOUT_MODEL:-}"
# Setup wizard welcome string names (zz_hubble_setupwizard); empty = find "Welcome!".
export HUBBLE_SUW_WELCOME_KEYS="${HUBBLE_SUW_WELCOME_KEYS:-}"
# OTA (zz_hubble_ota): releases of HUBBLE_OTA_REPO, manifest ota-<TARGET_CODENAME>.json
# per device. HUBBLE_OTA_MANIFEST_URL, when set, replaces the URL (empty disables checks).
export HUBBLE_OTA_REPO="${HUBBLE_OTA_REPO:-bbeguinstl/HubbleROM}"
[ -z "${HUBBLE_OTA_MANIFEST_URL+set}" ] || export HUBBLE_OTA_MANIFEST_URL
# HubbleROM's OTA signing key (hubble_ota.pk8 + hubble_ota.x509.pem), made by
# "./hubble.sh ota key". Kept outside the repository; never commit it.
HUBBLE_OTA_KEY_DIR="${HUBBLE_OTA_KEY_DIR:-$HOME/.hubble/keys}"

# ---------------------------------------------------------------- helpers ---

C_RED=$'\033[0;31m'; C_YEL=$'\033[0;33m'; C_GRN=$'\033[0;32m'; C_RST=$'\033[0m'
info() { echo "${C_GRN}[hubble]${C_RST} $*"; }
warn() { echo "${C_YEL}[hubble] WARNING:${C_RST} $*" >&2; }
die()  { echo "${C_RED}[hubble] ERROR:${C_RST} $*" >&2; exit 1; }

need_cmd()
{
    local missing=()
    local c
    for c in "$@"; do
        command -v "$c" > /dev/null 2>&1 || missing+=("$c")
    done
    [ "${#missing[@]}" -eq 0 ] || die "missing commands: ${missing[*]} (see docs/BUILDING.md)"
}

check_host()
{
    case "$HUBBLE_ROOT" in
        /mnt/[a-z]/*) die "the repository is on a Windows drive ($HUBBLE_ROOT). Clone it inside the WSL filesystem (e.g. ~/HubbleROM)." ;;
    esac
    if grep -qi microsoft /proc/version 2> /dev/null && [ ! -d /run/WSL ] && ! grep -q WSL2 /proc/version 2> /dev/null; then
        warn "this looks like WSL1; WSL2 is required (wsl --set-version <distro> 2)."
    fi
    if [ -f "$HUBBLE_ROOT/hubble.sh" ] && grep -q $'\r' "$HUBBLE_ROOT/hubble.sh"; then
        die "CRLF line endings detected. Run: git config core.autocrlf false && git checkout -- ."
    fi
}

check_base()
{
    [ -f "$BASE_DIR/buildenv.sh" ] || die "base/ is empty. Run: ./hubble.sh setup"
}

# ---------------------------------------------------------------- commands --

cmd_help()
{
    cat << EOF
HubbleROM build script

Commands:
  setup                 Fetch base/ (and its submodules) and assemble work/
  prepare               Re-assemble work/ from base/ + overlay/ + hubble/ (fast)
  import-fw <zip|dir> [MODEL] [CSC]
                        Import an Odin firmware downloaded by hand
                        (AP/BL/CP/CSC .tar.md5, zipped or in a folder).
                        MODEL/CSC are guessed from the file names when omitted.
  build [make_rom args] Prepare work/ and run the UN1CA build (make_rom)
  ssi-diff              Compare the source system (S26 Ultra, QSSI) with the
                        Exynos donor system (S26+, ESSI) after extraction
  inspect-source        Print the values of the extracted source firmware that
                        hubble/sources/<source>.sh must match
  status                Show the current configuration
  doctor                Check tools, RAM, disk, base and imported firmware
                        before a build (changes nothing)
  check                 Self-test the repository: shellcheck and tests/run.sh
                        (overlay XML, artwork, welcome.tsv, Hubble modules)
  all [firmware zip]    Everything in order, stopping at the first problem:
                        setup (if needed), check, doctor, import-fw, build
  ota key               Create HubbleROM's OTA signing key in
                        $HUBBLE_OTA_KEY_DIR (once; back it up)
  ota prepare|upload|publish <tag>
                        Publish an update for the ROM updater to
                        $HUBBLE_OTA_REPO releases (docs/OTA.md)
  clean [all]           Remove work/ (and out/ with "all"; keeps out/odin)
  help                  This text

Configuration (environment or hubble.local.env):
  HUBBLE_TARGET   device folder in target/      (now: $HUBBLE_TARGET)
  HUBBLE_SOURCE   source firmware profile        (now: $HUBBLE_SOURCE)
                  s26u = Galaxy S26 Ultra One UI 9.5 beta (default)
                  base = whatever base/ uses (S26+ One UI 9, known-good)
  HUBBLE_KERNEL   gmkernel | gmkernel-src | base | prebuilt | custom (now: $HUBBLE_KERNEL)
                  gmkernel = Linux 7.2 that boots One UI on the y2slte
                  (only display, touch, battery, suspend, DVFS work); base = base kernel
                  gmkernel-src = build GMKERNEL with hubble/kernel/gmkernel/<device>/*.patch
                  default: gmkernel on y2slte, base on other devices
  HUBBLE_DEBLOAT  light (base list) | full       (now: $HUBBLE_DEBLOAT)
  HUBBLE_ABOUT_DEVICE  source | real  About phone shows the source device
                  or the real one                (now: $HUBBLE_ABOUT_DEVICE)

Details: docs/BUILDING.md
EOF
}

cmd_setup()
{
    check_host
    need_cmd git rsync
    info "Fetching base/ (this downloads several GB the first time)..."
    git -C "$HUBBLE_ROOT" submodule sync --recursive
    git -C "$HUBBLE_ROOT" submodule update --init --recursive --progress base
    cmd_prepare
    info "Next steps:"
    info "  1. Install the build dependencies (docs/BUILDING.md)."
    info "  2. ./hubble.sh import-fw ~/Downloads/<S26 Ultra beta>.zip"
    info "  3. ./hubble.sh build"
}

cmd_prepare()
{
    check_host
    check_base
    need_cmd rsync

    info "Assembling work/ (base + overlay + hubble)..."
    mkdir -p "$OUT_ROOT" "$HUBBLE_OUT"

    # Large, read-only trees are hard-linked to save disk space; everything that
    # the build may edit or compile in place is copied.
    mkdir -p "$WORK_TREE"
    rsync -a --delete \
        --exclude='/.git' --exclude='/out' --exclude='/prebuilts' --exclude='/hubble' \
        "$BASE_DIR/" "$WORK_TREE/"
    mkdir -p "$WORK_TREE/prebuilts"
    rsync -a --delete --link-dest="$BASE_DIR/prebuilts/" \
        "$BASE_DIR/prebuilts/" "$WORK_TREE/prebuilts/"

    # No .git in work/: UN1CA's `git -C $SRC_DIR` calls resolve to the HubbleROM
    # repository (work/ is ignored by it), so builds are stamped with our commit.

    # Keep the base essi.sh as essi.base.sh: our essi.sh is a dispatcher.
    if [ -f "$WORK_TREE/unica/configs/essi.sh" ]; then
        mv -f "$WORK_TREE/unica/configs/essi.sh" "$WORK_TREE/unica/configs/essi.base.sh"
    fi

    # Overlay (same layout as base/). rsync writes new files, which breaks any
    # hard link, so base/ is never modified.
    rsync -a "$OVERLAY_DIR/" "$WORK_TREE/"
    rsync -a --delete "$HUBBLE_DIR/" "$WORK_TREE/hubble/"

    # Base patches (scripts that cannot be changed through the overlay).
    local p
    if compgen -G "$HUBBLE_ROOT/patches/base/*.patch" > /dev/null; then
        need_cmd patch
        for p in "$HUBBLE_ROOT"/patches/base/*.patch; do
            info "  applying patches/base/$(basename "$p")"
            patch -d "$WORK_TREE" -p1 --forward --no-backup-if-mismatch -s < "$p" \
                || die "patch failed: $p (base/ moved? see docs/UPDATING_BASE.md)"
        done
    fi

    # OTA key: zips are signed with it and its certificate goes in otacerts.zip
    # (patches/base/0003, zz_hubble_ota). Copied fresh on every assembly.
    if ota_key_present; then
        install -m 600 "$HUBBLE_OTA_KEY_DIR/hubble_ota.pk8" "$WORK_TREE/security/rom_ota.pk8"
        install -m 644 "$HUBBLE_OTA_KEY_DIR/hubble_ota.x509.pem" "$WORK_TREE/security/rom_ota.x509.pem"
        info "  signing with the HubbleROM OTA key ($(ota_key_fingerprint))"
    else
        warn "no OTA key in $HUBBLE_OTA_KEY_DIR: signing with the public AOSP test key (./hubble.sh ota key)"
    fi

    # Kernel selection: the base integration builds the kernel from source.
    local krnl_mod="$WORK_TREE/platform/exynos990/patches/extremekrnl"
    if [ -d "$krnl_mod" ]; then
        if [ "$HUBBLE_KERNEL" = "base" ]; then
            rm -f "$krnl_mod/disable"
        else
            touch "$krnl_mod/disable"
        fi
    fi

    # Persistent out/ shared across re-assemblies (firmwares, tools, caches).
    rm -rf "$WORK_TREE/out"
    ln -sfn "$OUT_ROOT" "$WORK_TREE/out"

    # Record what was assembled, for bug reports.
    {
        echo "hubble_commit=$(git -C "$HUBBLE_ROOT" rev-parse --short HEAD 2> /dev/null || echo unknown)"
        echo "base_commit=$(git -C "$BASE_DIR" rev-parse --short HEAD 2> /dev/null || echo unknown)"
        echo "target=$HUBBLE_TARGET"
        echo "source=$HUBBLE_SOURCE"
        echo "kernel=$HUBBLE_KERNEL"
        echo "debloat=$HUBBLE_DEBLOAT"
        echo "date=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    } > "$WORK_TREE/hubble/assembly.txt"

    [ -d "$WORK_TREE/target/$HUBBLE_TARGET" ] || die "target \"$HUBBLE_TARGET\" does not exist in work/target/"
    info "work/ ready (target=$HUBBLE_TARGET source=$HUBBLE_SOURCE kernel=$HUBBLE_KERNEL debloat=$HUBBLE_DEBLOAT)"
}

# Parses "<prefix>_<VERSION>_..." from an Odin file name.
odin_version()
{
    local dir="$1" prefix="$2" f
    f="$(find "$dir" -maxdepth 1 -type f -name "${prefix}_*.tar.md5" | head -n 1)"
    [ -n "$f" ] || return 1
    # The build id is the first "_"-separated token shaped like S948BXXU2ZZLC;
    # this skips CSC prefixes such as OMC_/OXM_/OXE_ in any order.
    grep -m 1 -E '^[A-Z][0-9]{3}[A-Z0-9]{5,}$' <<< "$(basename "$f" | tr '_' '\n')"
}

verify_md5()
{
    local f="$1" trailer stored calc len
    # Odin appends "<md5>  <name>\n" right after the tar's NUL padding.
    trailer="$(tail -c 300 "$f" | tr '\0' '\n' | tail -n 1)"
    stored="$(cut -d " " -f 1 <<< "$trailer")"
    [[ "$stored" =~ ^[0-9a-f]{32}$ ]] || { warn "no md5 trailer in $(basename "$f"), skipping check"; return 0; }
    len="$(printf '%s\n' "$trailer" | wc -c)"
    calc="$(head -c -"$len" "$f" | md5sum | cut -d " " -f 1)"
    [ "$calc" = "$stored" ] || die "MD5 mismatch: $(basename "$f") (download corrupted?)"
}

cmd_import_fw()
{
    local input="${1:-}" model="${2:-}" csc="${3:-}"
    [ -n "$input" ] || die "usage: ./hubble.sh import-fw <zip|dir> [MODEL] [CSC]"
    [ -e "$input" ] || die "not found: $input"
    need_cmd unzip md5sum

    local staging="$OUT_ROOT/odin/.import"
    rm -rf "$staging"; mkdir -p "$staging"

    if [ -f "$input" ]; then
        info "Unpacking $(basename "$input") (this takes a while)..."
        unzip -o -q "$input" -d "$staging"
    else
        info "Copying Odin files from $input..."
        find "$input" -maxdepth 2 -type f -name "*.tar.md5" -exec cp -t "$staging" {} +
    fi
    # Odin zips sometimes have a top folder.
    find "$staging" -mindepth 2 -type f -name "*.tar.md5" -exec mv -t "$staging" {} +

    local ap
    ap="$(find "$staging" -maxdepth 1 -type f -name "AP_*.tar.md5" | head -n 1)"
    [ -n "$ap" ] || die "no AP_*.tar.md5 found in $input (is this an Odin firmware?)"

    local ap_ver csc_ver cp_ver
    ap_ver="$(odin_version "$staging" AP)"
    csc_ver="$(odin_version "$staging" HOME_CSC || odin_version "$staging" CSC || echo "$ap_ver")"
    cp_ver="$(odin_version "$staging" CP || echo "$ap_ver")"

    if [ -z "$model" ]; then
        # AP_S948BXXU... -> SM-S948B (U1/W-style models: pass MODEL by hand)
        model="SM-$(sed -E 's/^([A-Z][0-9]{3}[A-Z]).*/\1/' <<< "$ap_ver")"
    fi
    if [ -z "$csc" ]; then
        csc="$(sed -nE 's/.*([A-Z]{3})beta.*/\1/p' <<< "$(basename "$input")" | head -n 1)"
        csc="${csc:-EUX}"
        warn "CSC not given, using \"$csc\" (pass it as the 3rd argument if wrong)"
    fi

    info "Firmware: $model / $csc  AP=$ap_ver CSC=$csc_ver CP=$cp_ver"

    if [ "${HUBBLE_SKIP_MD5:-false}" != "true" ]; then
        local f
        for f in "$staging"/*.tar.md5; do
            info "  verifying $(basename "$f")..."
            verify_md5 "$f"
        done
    fi

    local dest="$OUT_ROOT/odin/${model}_${csc}"
    rm -rf "$dest"; mkdir -p "$dest"
    mv "$staging"/*.tar.md5 "$dest/"
    rm -rf "$staging"
    local version="$ap_ver/$csc_ver/$cp_ver"
    echo -n "$version" > "$dest/.downloaded"
    # patches/base/0002: download_fw never touches a firmware with this marker.
    touch "$dest/.hubble_imported"
    rm -rf "$OUT_ROOT/fw/${model}_${csc}"

    mkdir -p "$HUBBLE_OUT"
    {
        echo "# Written by ./hubble.sh import-fw on $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        echo "HUBBLE_SOURCE_MODEL=\"$model\""
        echo "HUBBLE_SOURCE_CSC=\"$csc\""
        echo "HUBBLE_SOURCE_VERSION=\"$version\""
    } > "$HUBBLE_OUT/source-$model.env"

    info "Imported into out/odin/${model}_${csc} (version $version)"
}

cmd_build()
{
    check_host
    need_cmd git rsync
    cmd_prepare
    info "Starting UN1CA build for $HUBBLE_TARGET..."
    (
        cd "$WORK_TREE"
        set +eu
        # shellcheck disable=SC1091
        source ./buildenv.sh "$HUBBLE_TARGET" || exit 1
        run_cmd make_rom "$@"
    )
}

fw_dir_of()
{
    # SOURCE_FIRMWARE "SM-S948B/EUX/..." -> out/fw/SM-S948B_EUX
    local s="$1"
    echo "$OUT_ROOT/fw/$(cut -d / -f 1 <<< "$s")_$(cut -d / -f 2 <<< "$s")"
}

load_source_profile()
{
    check_base
    # Prefer the assembled tree; fall back to the repository copy.
    (
        # The profiles are written for the UN1CA scripts, not for set -eu.
        set +eu
        SRC_DIR="$WORK_TREE"
        [ -d "$SRC_DIR/hubble" ] || SRC_DIR="$HUBBLE_ROOT"
        export SRC_DIR OUT_DIR="$OUT_ROOT"
        # shellcheck disable=SC1090
        source "$SRC_DIR/hubble/sources/select.sh"
        echo "SOURCE_FIRMWARE=$SOURCE_FIRMWARE"
        echo "DONOR_FIRMWARE=${HUBBLE_ESSI_DONOR:-}"
    )
}

cmd_ssi_diff()
{
    local vars src donor
    vars="$(load_source_profile)"
    src="$(fw_dir_of "$(sed -n 's/^SOURCE_FIRMWARE=//p' <<< "$vars")")"
    donor="$(sed -n 's/^DONOR_FIRMWARE=//p' <<< "$vars")"
    [ -n "$donor" ] || die "the \"$HUBBLE_SOURCE\" profile has no ESSI donor"
    donor="$(fw_dir_of "$donor")"
    [ -d "$src/system" ] || die "source not extracted yet: $src (run a build first, or run_cmd extract_fw)"
    [ -d "$donor/system" ] || die "donor not extracted yet: $donor"

    local outd="$HUBBLE_OUT/ssi-diff"
    mkdir -p "$outd"
    (cd "$src/system" && find . -type f -o -type l | sed 's|^\./||' | LC_ALL=C sort) > "$outd/source.txt"
    (cd "$donor/system" && find . -type f -o -type l | sed 's|^\./||' | LC_ALL=C sort) > "$outd/donor.txt"
    LC_ALL=C comm -13 "$outd/source.txt" "$outd/donor.txt" > "$outd/essi_only.txt"
    LC_ALL=C comm -23 "$outd/source.txt" "$outd/donor.txt" > "$outd/qssi_only.txt"
    # Narrow the ESSI-only list to native code and HAL/VINTF glue, the parts that
    # actually bind the framework to Exynos hardware. Apps are reviewed by hand.
    grep -E '(^|/)(lib|lib64|bin|etc/vintf|etc/init|etc/permissions|framework)/' "$outd/essi_only.txt" \
        > "$outd/essi_only_native.txt" || true
    info "Written to out/hubble/ssi-diff/:"
    info "  essi_only.txt         $(wc -l < "$outd/essi_only.txt") files only in the Exynos donor"
    info "  essi_only_native.txt  $(wc -l < "$outd/essi_only_native.txt") of them are libs/bins/HAL glue"
    info "  qssi_only.txt         $(wc -l < "$outd/qssi_only.txt") files only in the S26 Ultra (Qualcomm)"
    info "Review them and copy what is needed into hubble/ssi/essi_import.list (docs/PORTING_NOTES.md)."
}

cmd_inspect_source()
{
    local vars src prop ff
    vars="$(load_source_profile)"
    src="$(fw_dir_of "$(sed -n 's/^SOURCE_FIRMWARE=//p' <<< "$vars")")"
    [ -d "$src/system" ] || die "source not extracted yet: $src"
    prop="$(find "$src/system" -maxdepth 2 -name build.prop | head -n 1)"
    ff="$(find "$src/system" -path '*etc/floating_feature.xml' | head -n 1)"
    echo "== $src"
    grep -E '^ro\.(build\.version\.(sdk|release|incremental)|product\.first_api_level|build\.display\.id)=' "$prop" || true
    grep -E '^ro\.(board\.api_level|vendor\.api_level)=' "$src"/vendor/build.prop 2> /dev/null || true
    [ -f "$src/os_partitions_metadata.txt" ] && grep -E 'group|virtual_ab' "$src/os_partitions_metadata.txt" || true
    if [ -n "$ff" ]; then
        echo "== floating_feature (keys used by hubble/sources/s26u.sh)"
        grep -E 'RECORDALIVE|ACH_RINGTONE|DUAL_SPEAKER|VIRTUAL_VIBRATION|A2DP|XLNA|HEAD_SAR|CAMERAX|CUTOUT|MASS_APP|SDK_SERVICE|MDNIE|DYN_RESOLUTION|EMBEDDED_SIM|DVFS_POLICY|SSRM_POLICY|FINGERPRINT_CONFIG_SENSOR|COLOR_WEAKNESS|AUTO_BRIGHTNESS|HFR|SEAMLESS|ESE_|RIL_|WLAN_' "$ff" || true
    fi
}

cmd_status()
{
    echo "HubbleROM:     $(git -C "$HUBBLE_ROOT" rev-parse --short HEAD 2> /dev/null || echo '?')"
    echo "base:          $(git -C "$BASE_DIR" rev-parse --short HEAD 2> /dev/null || echo 'not fetched')"
    echo "target:        $HUBBLE_TARGET"
    echo "source:        $HUBBLE_SOURCE"
    echo "kernel:        $HUBBLE_KERNEL"
    echo "debloat:       $HUBBLE_DEBLOAT"
    echo "work/:         $([ -f "$WORK_TREE/hubble/assembly.txt" ] && echo assembled || echo missing)"
    echo "odin imports:  $(find "$OUT_ROOT/odin" -mindepth 1 -maxdepth 1 -type d ! -name '.*' -printf '%f ' 2> /dev/null)"
    df -h "$HUBBLE_ROOT" | tail -n 1 | awk '{print "free disk:     " $4}'
}

# Checks everything a build needs, without changing anything. Run it before a
# long build: the first one downloads ~20 GB and runs for hours.
cmd_doctor()
{
    local fails=0 warns=0
    ok()   { echo "  ${C_GRN}OK${C_RST}    $*"; }
    bad()  { echo "  ${C_RED}FAIL${C_RST}  $*"; fails=$((fails + 1)); }
    meh()  { echo "  ${C_YEL}WARN${C_RST}  $*"; warns=$((warns + 1)); }

    echo "Host"
    case "$HUBBLE_ROOT" in
        /mnt/[a-z]/*) bad "repository on a Windows drive ($HUBBLE_ROOT); clone it into ~/HubbleROM" ;;
        *) ok "repository in the Linux filesystem ($HUBBLE_ROOT)" ;;
    esac
    if grep -qi microsoft /proc/version 2> /dev/null; then
        if [ -d /run/WSL ] || grep -q WSL2 /proc/version 2> /dev/null; then
            ok "WSL2"
        else
            bad "WSL1 detected; run in PowerShell: wsl --set-version <distro> 2"
        fi
    fi
    if grep -q $'\r' "$HUBBLE_ROOT/hubble.sh"; then
        bad "CRLF checkout; run: git config core.autocrlf false && git checkout -- ."
    else
        ok "LF line endings"
    fi
    if [ "$(git config --get core.autocrlf || echo false)" != "false" ]; then
        meh "git core.autocrlf is not false; run: git config --global core.autocrlf false"
    fi

    local mem_gb swap_gb disk_gb
    mem_gb=$(awk '/^MemTotal:/ { printf "%d", $2 / 1048576 + 0.5 }' /proc/meminfo)
    swap_gb=$(awk '/^SwapTotal:/ { printf "%d", $2 / 1048576 + 0.5 }' /proc/meminfo)
    disk_gb=$(df -P -BG "$HUBBLE_ROOT" | awk 'NR == 2 { sub(/G/, "", $4); print $4 }')
    if [ "$mem_gb" -ge 9 ]; then ok "RAM ${mem_gb} GB"
    else meh "RAM ${mem_gb} GB; give WSL 10 GB in %UserProfile%\\.wslconfig (docs/BUILDING.md)"; fi
    if [ "$swap_gb" -ge 12 ]; then ok "swap ${swap_gb} GB"
    else meh "swap ${swap_gb} GB; 16 GB avoids out-of-memory kills (swap= in .wslconfig)"; fi
    if [ "$disk_gb" -ge 150 ]; then ok "free disk ${disk_gb} GB"
    elif [ "$disk_gb" -ge 80 ]; then meh "free disk ${disk_gb} GB; a full build needs ~150 GB"
    else bad "free disk ${disk_gb} GB; a full build needs ~150 GB"; fi

    echo "Tools"
    local c missing=()
    for c in git rsync unzip zip 7z python3 wget setfattr ccache clang ld.lld ffmpeg cwebp \
            protoc make gcc g++ aarch64-linux-gnu-gcc java cargo cpio md5sum xxd; do
        command -v "$c" > /dev/null 2>&1 || missing+=("$c")
    done
    if [ "${#missing[@]}" -eq 0 ]; then
        ok "all build tools found"
    else
        bad "missing: ${missing[*]} (apt line in docs/BUILDING.md; cpio: sudo apt install -y cpio)"
    fi
    if command -v java > /dev/null 2>&1; then
        local jv
        jv=$(java -version 2>&1 | sed -n -E 's/.*version "([0-9]+).*/\1/p' | head -n 1)
        if [ -n "$jv" ] && [ "$jv" -ge 17 ]; then ok "Java $jv"
        else meh "Java ${jv:-unknown}; apktool wants 17 or newer (openjdk-17-jdk-headless)"; fi
    fi
    if command -v mkbootimg > /dev/null 2>&1; then
        ok "mkbootimg"
    else
        meh "mkbootimg not in PATH; fine if the base builds it, else install the mkbootimg package"
    fi

    echo "Sources"
    local sub
    sub=$(git -C "$HUBBLE_ROOT" submodule status base 2> /dev/null | cut -c1)
    if [ ! -f "$BASE_DIR/buildenv.sh" ]; then
        bad "base/ is empty; run: ./hubble.sh setup"
    elif [ "$sub" = "+" ]; then
        meh "base/ is not at the commit this branch expects; run: git submodule update --init --depth 1 base"
    else
        ok "base/ at $(git -C "$BASE_DIR" rev-parse --short HEAD 2> /dev/null)"
    fi
    if [ "$HUBBLE_KERNEL" = "gmkernel" ]; then
        if command -v curl > /dev/null 2>&1; then
            ok "curl (downloads GMKERNEL 7.2 from the kernel-builds branch)"
        else
            bad "HUBBLE_KERNEL=gmkernel needs curl: sudo apt install -y curl"
        fi
    fi
    if [ "$HUBBLE_KERNEL" = "gmkernel-src" ]; then
        local kmiss="" ktool
        for ktool in aarch64-linux-gnu-gcc bc bison flex make python3 cpio; do
            command -v "$ktool" > /dev/null 2>&1 || kmiss="$kmiss $ktool"
        done
        if [ -z "$kmiss" ]; then
            ok "kernel build tools (HUBBLE_KERNEL=gmkernel-src)"
        else
            bad "HUBBLE_KERNEL=gmkernel-src misses:$kmiss; run: sudo apt install -y gcc-aarch64-linux-gnu bc bison flex make python3 cpio libssl-dev libelf-dev"
        fi
    fi
    if ota_key_present; then
        ok "HubbleROM OTA key ($HUBBLE_OTA_KEY_DIR)"
    else
        meh "no OTA key; zips are signed with the public test key (./hubble.sh ota key, then back it up)"
    fi
    if [ -f "$LOCAL_ENV" ]; then ok "hubble.local.env present"
    else meh "no hubble.local.env; defaults are used (cp hubble.local.env.example hubble.local.env)"; fi
    if [ "$HUBBLE_SOURCE" = "s26u" ]; then
        if [ -f "$OUT_ROOT/odin/SM-S948B_EUX/.hubble_imported" ]; then
            ok "S26 Ultra beta imported (out/odin/SM-S948B_EUX)"
        elif [ -n "${HUBBLE_FW_PENDING:-}" ]; then
            ok "S26 Ultra beta will be imported from $(basename "$HUBBLE_FW_PENDING")"
        else
            bad "S26 Ultra beta not imported; run: ./hubble.sh import-fw <beta zip> SM-S948B EUX"
        fi
    fi
    if [ ! -d "$BASE_DIR/target/$HUBBLE_TARGET" ] && [ -f "$BASE_DIR/buildenv.sh" ]; then
        bad "HUBBLE_TARGET=$HUBBLE_TARGET is not a device of the base (ls base/target)"
    else
        ok "device $HUBBLE_TARGET, kernel $HUBBLE_KERNEL (docs/DEVICES.md)"
    fi
    echo "  info  the build downloads the S26+ (SM-S947B) and the device's stock firmware from Samsung"
    echo "        the first time (~20 GB) unless they are already in out/odin/"

    echo
    if [ "$fails" -gt 0 ]; then
        echo "${C_RED}$fails problem(s) to fix before ./hubble.sh build${C_RST} ($warns warning(s))"
        return 1
    fi
    echo "${C_GRN}Ready to build${C_RST} ($warns warning(s))"
}

# Repository self-test: shellcheck on every script and tests/run.sh (overlay XML,
# artwork, welcome.tsv, the Hubble modules on mock APKs). Seconds, offline.
cmd_check()
{
    local rc=0
    if command -v shellcheck > /dev/null 2>&1; then
        info "shellcheck..."
        (cd "$HUBBLE_ROOT" && git ls-files -z '*.sh' | xargs -0 shellcheck -x -S warning) \
            && info "shellcheck: no warnings" || rc=1
    else
        warn "shellcheck not installed (sudo apt install -y shellcheck); skipping it"
    fi
    info "tests/run.sh..."
    "$HUBBLE_ROOT/tests/run.sh" || rc=1
    [ "$rc" -eq 0 ] || { echo "${C_RED}check failed${C_RST}"; return 1; }
    info "check passed"
}

# Everything from a fresh clone to the zip, stopping at the first problem:
# setup (if base/ is empty) -> check -> doctor -> import-fw (if given) -> build.
cmd_all()
{
    local fw="${1:-}"
    [ "$#" -le 1 ] || die "usage: ./hubble.sh all [firmware zip|dir]"
    check_host
    if [ -n "$fw" ]; then
        [ -e "$fw" ] || die "not found: $fw"
        fw="$(cd "$(dirname "$fw")" && pwd -P)/$(basename "$fw")"
    fi

    info "[1/5] base/"
    if [ -f "$BASE_DIR/buildenv.sh" ]; then
        info "base/ already fetched"
    else
        cmd_setup
    fi

    info "[2/5] check"
    cmd_check || die "fix the check failures above first (they are in the repository, not your PC)"

    info "[3/5] doctor"
    HUBBLE_FW_PENDING="$fw" cmd_doctor || die "fix the FAIL lines above, then run the same command again"

    info "[4/5] firmware"
    if [ -z "$fw" ]; then
        info "no firmware given; using what is already in out/odin/"
    elif [ "$HUBBLE_SOURCE" = "s26u" ] && [ -f "$OUT_ROOT/odin/SM-S948B_EUX/.hubble_imported" ] \
            && [ "${HUBBLE_REIMPORT:-false}" != "true" ]; then
        info "S26 Ultra beta already imported; skipping (HUBBLE_REIMPORT=true to import again)"
    elif [ "$HUBBLE_SOURCE" = "s26u" ]; then
        cmd_import_fw "$fw" SM-S948B EUX
    else
        cmd_import_fw "$fw"
    fi

    info "[5/5] build (hours; the first one downloads ~20 GB)"
    cmd_build
    info "Done. The flashable zip is in out/ (see docs/BUILDING.md, \"Flash\")."
}

ota_key_present()
{
    [ -f "$HUBBLE_OTA_KEY_DIR/hubble_ota.pk8" ] && [ -f "$HUBBLE_OTA_KEY_DIR/hubble_ota.x509.pem" ]
}

ota_key_fingerprint()
{
    openssl x509 -in "$HUBBLE_OTA_KEY_DIR/hubble_ota.x509.pem" -noout -fingerprint -sha256 2> /dev/null \
        | sed 's/^.*=//' || echo "unreadable certificate"
}

# Creates the OTA signing key once: RSA 4096, the format signapk takes (PKCS#8
# DER private key, X.509 PEM certificate). Refuses to replace an existing key:
# phones only accept updates signed with the key their build shipped with.
cmd_ota_key()
{
    need_cmd openssl
    if ota_key_present; then
        info "OTA key already exists in $HUBBLE_OTA_KEY_DIR ($(ota_key_fingerprint)); not replacing it"
        return 0
    fi
    [ ! -e "$HUBBLE_OTA_KEY_DIR/hubble_ota.pk8" ] && [ ! -e "$HUBBLE_OTA_KEY_DIR/hubble_ota.x509.pem" ] \
        || die "half a key in $HUBBLE_OTA_KEY_DIR; restore it from your backup or remove it"
    case "$HUBBLE_OTA_KEY_DIR/" in
        "$HUBBLE_ROOT"/*) die "HUBBLE_OTA_KEY_DIR is inside the repository; keep the key outside it" ;;
    esac
    mkdir -p "$HUBBLE_OTA_KEY_DIR"
    chmod 700 "$HUBBLE_OTA_KEY_DIR"
    local tmp
    tmp="$(mktemp -d "$HUBBLE_OTA_KEY_DIR/.new.XXXXXX")"
    (
        umask 077
        openssl genrsa -out "$tmp/key.pem" 4096 2> /dev/null &&
        openssl req -new -x509 -sha256 -days 10950 -key "$tmp/key.pem" \
            -subj "/O=HubbleROM/CN=HubbleROM OTA" -out "$tmp/hubble_ota.x509.pem" &&
        openssl pkcs8 -topk8 -nocrypt -inform PEM -outform DER \
            -in "$tmp/key.pem" -out "$tmp/hubble_ota.pk8"
    ) || { rm -rf "$tmp"; die "openssl failed to create the key"; }
    mv "$tmp/hubble_ota.pk8" "$tmp/hubble_ota.x509.pem" "$HUBBLE_OTA_KEY_DIR/"
    rm -rf "$tmp"
    info "OTA key created in $HUBBLE_OTA_KEY_DIR ($(ota_key_fingerprint))"
    warn "back up $HUBBLE_OTA_KEY_DIR somewhere safe and private (not GitHub)."
    warn "if it is lost, phones running your builds can no longer take your OTAs."
}

# Publishes an OTA with the base's scripts/fota_release.py, to HubbleROM's
# releases instead of the base author's. Runs on the user's PC (gh logged in).
cmd_ota()
{
    local sub="${1:-}"
    [ -n "$sub" ] && shift
    if [ "$sub" = "key" ]; then
        cmd_ota_key
        return
    fi
    check_base
    if [ "$sub" = "prepare" ] || [ "$sub" = "upload" ]; then
        ota_key_present || [ "${HUBBLE_OTA_ALLOW_TESTKEY:-false}" = "true" ] \
            || die "no OTA key: anyone can sign test-key updates. Run ./hubble.sh ota key and rebuild (HUBBLE_OTA_ALLOW_TESTKEY=true overrides)"
    fi
    [ -x "$WORK_TREE/scripts/fota_release.py" ] || die "work/ not assembled or no scripts/fota_release.py; run ./hubble.sh prepare"
    case "$sub" in
        prepare) (cd "$WORK_TREE" && ./scripts/fota_release.py prepare --repo "$HUBBLE_OTA_REPO" "$@") ;;
        upload) (cd "$WORK_TREE" && ./scripts/fota_release.py upload --repo "$HUBBLE_OTA_REPO" "$@") ;;
        publish)
            [ -n "${1:-}" ] || die "usage: ./hubble.sh ota publish <tag>"
            need_cmd gh
            gh release edit "$1" -R "$HUBBLE_OTA_REPO" --draft=false --latest
            ;;
        *) die "usage: ./hubble.sh ota key|prepare|upload|publish <tag> (docs/OTA.md)" ;;
    esac
}

cmd_clean()
{
    rm -rf "$WORK_TREE"
    if [ "${1:-}" = "all" ]; then
        find "$OUT_ROOT" -mindepth 1 -maxdepth 1 ! -name odin ! -name hubble -exec rm -rf {} + 2> /dev/null || true
        info "Removed work/ and out/ (kept out/odin and out/hubble)."
    else
        info "Removed work/."
    fi
}

# ------------------------------------------------------------------- main ---

CMD="${1:-help}"
shift || true
case "$CMD" in
    setup) cmd_setup "$@" ;;
    prepare) cmd_prepare "$@" ;;
    import-fw) cmd_import_fw "$@" ;;
    build) cmd_build "$@" ;;
    ssi-diff) cmd_ssi_diff "$@" ;;
    inspect-source) cmd_inspect_source "$@" ;;
    status) cmd_status "$@" ;;
    doctor) cmd_doctor "$@" ;;
    check) cmd_check "$@" ;;
    all) cmd_all "$@" ;;
    ota) cmd_ota "$@" ;;
    clean) cmd_clean "$@" ;;
    help|-h|--help) cmd_help ;;
    *) die "unknown command: $CMD (./hubble.sh help)" ;;
esac
