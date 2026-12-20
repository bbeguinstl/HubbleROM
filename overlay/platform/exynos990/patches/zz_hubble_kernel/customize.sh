# shellcheck shell=bash disable=SC2034
# HubbleROM kernel slot. HUBBLE_KERNEL selects the kernel in the zip:
#
#   gmkernel  GMKERNEL 7.2 (default on the y2slte): download the device's
#             build from the kernel-builds branch, check its SHA-256 and ship
#             its boot.img and dtbo. y2slte: the build that booted on an
#             SM-G985F, dtbo as dtbo_lte.img (LTE only). z3s: built, never
#             booted; dtbo as dtbo.img.
#   gmkernel-src
#             build GMKERNEL from source: clone HUBBLE_GMKERNEL_REPO
#             (HUBBLE_GMKERNEL_BRANCH), apply the device maintainers' kernel
#             patches from hubble/kernel/gmkernel/<HUBBLE_TARGET>/*.patch with
#             git am, run ./build.sh -m <HUBBLE_TARGET> -k (root: sKernelSU) and
#             ship the images.
#             The patches are later sent to GMKERNEL (docs/DEVICES.md).
#   base      the base tree's extremekrnl module builds it (this module does
#             nothing)
#   prebuilt  copy hubble/kernel/prebuilt/<TARGET_CODENAME>/{boot,dtbo,dtbo_lte}.img
#   custom    clone/build HUBBLE_KERNEL_REPO (HUBBLE_KERNEL_BRANCH) with
#             HUBBLE_KERNEL_BUILD_CMD; the command must leave the images in
#             HUBBLE_KERNEL_OUT (relative to the kernel tree; default
#             out/<TARGET_CODENAME>)
#
# `./hubble.sh prepare` disables the extremekrnl module for prebuilt/custom.
# Contract for any kernel plugged in here: docs/KERNEL.md.

source "$SRC_DIR/hubble/lib.sh" || return 1
HUBBLE_LOAD_PROFILE || ABORT "HubbleROM: cannot load the source profile"

HUBBLE_INSTALL_KERNEL_IMAGES()
{
    local DIR="$1" IMG
    [ -s "$DIR/boot.img" ] || ABORT "HubbleROM: $DIR/boot.img not found"
    mkdir -p "$WORK_DIR/kernel"
    rm -f "$WORK_DIR/kernel/boot.img" "$WORK_DIR/kernel/dtbo.img" "$WORK_DIR/kernel/dtbo_lte.img"
    for IMG in boot.img dtbo.img dtbo_lte.img; do
        if [ -s "$DIR/$IMG" ]; then
            cp -a "$DIR/$IMG" "$WORK_DIR/kernel/$IMG"
            LOG "- Using $IMG from ${DIR//$SRC_DIR\//} ($(sha256sum "$DIR/$IMG" | cut -c 1-16))"
        fi
    done
    [ -s "$WORK_DIR/kernel/dtbo.img" ] || [ -s "$WORK_DIR/kernel/dtbo_lte.img" ] || LOGW "HubbleROM: no dtbo.img provided, the zip will keep the device's current dtbo"
}

# GMKERNEL builds on the kernel-builds branch: <target> <file> <sha256> <dtbo name>.
case "${HUBBLE_TARGET:-}" in
    y2slte)
        HUBBLE_GMK_FILE="y2slte/GMKERNEL-y2slte-65ad0e5-ramdiskfix.zip"
        HUBBLE_GMK_SHA="28a776655ee276d6f19d048acae9acf9230112a3769fa0c1fc1a73504defa98e"
        HUBBLE_GMK_DTBO="dtbo_lte.img"
        HUBBLE_GMK_STATE="booted on an SM-G985F; on One UI only display, touch, battery, suspend and DVFS work, treat everything else as broken"
        ;;
    z3s)
        HUBBLE_GMK_FILE="z3s/GMKERNEL-z3s-4ed9464.zip"
        HUBBLE_GMK_SHA="cefe9184372776ba5183467eecd0ea0c3e8d5be4a372d493da6357e214e70614"
        HUBBLE_GMK_DTBO="dtbo.img"
        HUBBLE_GMK_STATE="built, NEVER booted on an SM-G988B; only 8 GB of RAM used; expect at best what the y2slte has (display, touch, battery)"
        ;;
    *)
        HUBBLE_GMK_FILE="" HUBBLE_GMK_SHA="" HUBBLE_GMK_DTBO="" HUBBLE_GMK_STATE=""
        ;;
esac
HUBBLE_GMKERNEL_URL="${HUBBLE_GMKERNEL_URL:-${HUBBLE_GMK_FILE:+https://github.com/bbeguinstl/HubbleROM/raw/kernel-builds/gmkernel/$HUBBLE_GMK_FILE}}"
HUBBLE_GMKERNEL_GH="${HUBBLE_GMKERNEL_GH-${HUBBLE_GMK_FILE:+repos/bbeguinstl/HubbleROM/contents/gmkernel/$HUBBLE_GMK_FILE?ref=kernel-builds}}"
HUBBLE_GMKERNEL_SHA256="${HUBBLE_GMKERNEL_SHA256:-$HUBBLE_GMK_SHA}"

case "$HUBBLE_KERNEL" in
    gmkernel)
        [ -n "$HUBBLE_GMK_DTBO" ] || ABORT "HubbleROM: HUBBLE_KERNEL=gmkernel has builds for y2slte and z3s only (target ${HUBBLE_TARGET:-?}); use HUBBLE_KERNEL=base"
        HUBBLE_GMK_DIR="$OUT_DIR/hubble/gmkernel"
        HUBBLE_GMK_ZIP="$HUBBLE_GMK_DIR/${HUBBLE_GMKERNEL_URL##*/}"
        mkdir -p "$HUBBLE_GMK_DIR"
        if [ ! -s "$HUBBLE_GMK_ZIP" ] || ! sha256sum "$HUBBLE_GMK_ZIP" | grep -q "^$HUBBLE_GMKERNEL_SHA256 "; then
            LOG "- Downloading GMKERNEL: $HUBBLE_GMKERNEL_URL"
            # Plain download (the repository is public). If it fails, try the
            # user's gh login through the contents API (e.g. a private fork).
            if ! curl -fsL --retry 3 -o "$HUBBLE_GMK_ZIP.part" "$HUBBLE_GMKERNEL_URL"; then
                command -v gh > /dev/null 2>&1 && [ -n "$HUBBLE_GMKERNEL_GH" ] \
                    || ABORT "HubbleROM: GMKERNEL download failed (no network? or set HUBBLE_GMKERNEL_URL)"
                LOG "- Plain download refused, using gh: $HUBBLE_GMKERNEL_GH"
                gh api -H "Accept: application/vnd.github.raw" "$HUBBLE_GMKERNEL_GH" > "$HUBBLE_GMK_ZIP.part" \
                    || ABORT "HubbleROM: GMKERNEL download failed (run: gh auth login)"
            fi
            mv -f "$HUBBLE_GMK_ZIP.part" "$HUBBLE_GMK_ZIP"
        fi
        sha256sum "$HUBBLE_GMK_ZIP" | grep -q "^$HUBBLE_GMKERNEL_SHA256 " \
            || ABORT "HubbleROM: GMKERNEL zip SHA-256 mismatch ($HUBBLE_GMK_ZIP)"
        rm -rf "$HUBBLE_GMK_DIR/img"; mkdir -p "$HUBBLE_GMK_DIR/img"
        unzip -p "$HUBBLE_GMK_ZIP" "files/$HUBBLE_TARGET/boot.img" > "$HUBBLE_GMK_DIR/img/boot.img" \
            && unzip -p "$HUBBLE_GMK_ZIP" "files/$HUBBLE_TARGET/dtbo.img" > "$HUBBLE_GMK_DIR/img/$HUBBLE_GMK_DTBO" \
            || ABORT "HubbleROM: GMKERNEL zip has no $HUBBLE_TARGET images"
        LOGW "HubbleROM: kernel GMKERNEL 7.2 ($HUBBLE_TARGET): $HUBBLE_GMK_STATE (docs/KERNEL.md)"
        HUBBLE_INSTALL_KERNEL_IMAGES "$HUBBLE_GMK_DIR/img"
        unset HUBBLE_GMK_DIR HUBBLE_GMK_ZIP
        ;;
    gmkernel-src)
        [ -n "$HUBBLE_GMK_DTBO" ] || ABORT "HubbleROM: GMKERNEL has a HubbleROM board for y2slte and z3s only (target ${HUBBLE_TARGET:-?})"
        HUBBLE_GMK_REPO="${HUBBLE_GMKERNEL_REPO:-https://github.com/edugrepo1-jpg/GMKERNEL}"
        HUBBLE_GMK_BRANCH="${HUBBLE_GMKERNEL_BRANCH:-exynos990-mainline-7}"
        HUBBLE_GMK_SRC="$OUT_DIR/hubble/gmkernel-src"
        HUBBLE_GMK_PATCHES="$SRC_DIR/hubble/kernel/gmkernel/$HUBBLE_TARGET"
        if [ ! -d "$HUBBLE_GMK_SRC/.git" ]; then
            rm -rf "$HUBBLE_GMK_SRC"
            LOG "- Cloning GMKERNEL $HUBBLE_GMK_BRANCH from $HUBBLE_GMK_REPO"
            git clone -q --depth 50 -b "$HUBBLE_GMK_BRANCH" "$HUBBLE_GMK_REPO" "$HUBBLE_GMK_SRC" \
                || ABORT "HubbleROM: GMKERNEL clone failed ($HUBBLE_GMK_REPO)"
            git -C "$HUBBLE_GMK_SRC" rev-parse HEAD > "$HUBBLE_GMK_SRC/.git/hubble-base"
        elif [ "${HUBBLE_GMKERNEL_SYNC:-true}" = "true" ]; then
            git -C "$HUBBLE_GMK_SRC" fetch -q --depth 50 origin "$HUBBLE_GMK_BRANCH" \
                || ABORT "HubbleROM: GMKERNEL fetch failed (HUBBLE_GMKERNEL_SYNC=false builds the last fetched tree)"
            git -C "$HUBBLE_GMK_SRC" rev-parse FETCH_HEAD > "$HUBBLE_GMK_SRC/.git/hubble-base"
        fi
        # Start from the fetched branch every time, so patches are never applied twice.
        git -C "$HUBBLE_GMK_SRC" am --abort > /dev/null 2>&1 || true
        git -C "$HUBBLE_GMK_SRC" reset -q --hard "$(cat "$HUBBLE_GMK_SRC/.git/hubble-base")" \
            || ABORT "HubbleROM: cannot reset the GMKERNEL tree (remove out/hubble/gmkernel-src)"
        git -C "$HUBBLE_GMK_SRC" clean -qfdx -e build/out -e out
        LOG "- GMKERNEL $HUBBLE_GMK_BRANCH at $(git -C "$HUBBLE_GMK_SRC" rev-parse --short HEAD)"
        if compgen -G "$HUBBLE_GMK_PATCHES/*.patch" > /dev/null; then
            for HUBBLE_GMK_P in "$HUBBLE_GMK_PATCHES"/*.patch; do
                LOG "- Applying kernel patch ${HUBBLE_GMK_P//$SRC_DIR\//}"
                GIT_COMMITTER_NAME=HubbleROM GIT_COMMITTER_EMAIL=build@hubblerom.invalid \
                    git -C "$HUBBLE_GMK_SRC" am -q --keep-cr "$HUBBLE_GMK_P" \
                    || { git -C "$HUBBLE_GMK_SRC" am --abort > /dev/null 2>&1; ABORT "HubbleROM: kernel patch does not apply on GMKERNEL $HUBBLE_GMK_BRANCH: ${HUBBLE_GMK_P//$SRC_DIR\//} (rebase it, or it is already upstream: remove it)"; }
            done
        else
            LOG "- No kernel patches for $HUBBLE_TARGET (hubble/kernel/gmkernel/$HUBBLE_TARGET/)"
        fi
        LOG "- Building GMKERNEL for $HUBBLE_TARGET (./build.sh -m $HUBBLE_TARGET -k --no-zip, root: sKernelSU)"
        (cd "$HUBBLE_GMK_SRC" && ./build.sh -m "$HUBBLE_TARGET" -k --no-zip) \
            || ABORT "HubbleROM: GMKERNEL build failed (log above)"
        HUBBLE_GMK_DIR="$OUT_DIR/hubble/gmkernel-src-img"
        rm -rf "$HUBBLE_GMK_DIR"; mkdir -p "$HUBBLE_GMK_DIR"
        cp "$HUBBLE_GMK_SRC/build/out/$HUBBLE_TARGET/boot.img" "$HUBBLE_GMK_DIR/boot.img" \
            && cp "$HUBBLE_GMK_SRC/build/out/$HUBBLE_TARGET/dtbo.img" "$HUBBLE_GMK_DIR/$HUBBLE_GMK_DTBO" \
            || ABORT "HubbleROM: GMKERNEL build left no boot.img/dtbo.img"
        LOGW "HubbleROM: kernel GMKERNEL 7.2 built from source with the HubbleROM kernel patches ($HUBBLE_TARGET); see docs/DEVICES.md"
        HUBBLE_INSTALL_KERNEL_IMAGES "$HUBBLE_GMK_DIR"
        unset HUBBLE_GMK_REPO HUBBLE_GMK_BRANCH HUBBLE_GMK_SRC HUBBLE_GMK_PATCHES HUBBLE_GMK_P HUBBLE_GMK_DIR
        ;;
    base)
        LOG "- Kernel: base (extremekrnl)"
        ;;
    prebuilt)
        HUBBLE_INSTALL_KERNEL_IMAGES "$SRC_DIR/hubble/kernel/prebuilt/$TARGET_CODENAME"
        ;;
    custom)
        [ -n "${HUBBLE_KERNEL_REPO:-}" ] || ABORT "HubbleROM: HUBBLE_KERNEL=custom needs HUBBLE_KERNEL_REPO"
        HUBBLE_KERNEL_DIR="$OUT_DIR/hubble/kernel-src"
        if [ ! -d "$HUBBLE_KERNEL_DIR/.git" ]; then
            EVAL "git clone --recurse-submodules ${HUBBLE_KERNEL_BRANCH:+-b \"$HUBBLE_KERNEL_BRANCH\"} \"$HUBBLE_KERNEL_REPO\" \"$HUBBLE_KERNEL_DIR\"" \
                || ABORT "HubbleROM: kernel clone failed"
        elif [ "${HUBBLE_KERNEL_SYNC:-true}" = "true" ]; then
            EVAL "git -C \"$HUBBLE_KERNEL_DIR\" pull --ff-only" || LOGW "HubbleROM: kernel tree not updated (local changes?)"
        fi
        HUBBLE_KERNEL_BUILD_CMD="${HUBBLE_KERNEL_BUILD_CMD:-./build.sh -m $TARGET_CODENAME -k y -r n}"
        LOG "- Building custom kernel: $HUBBLE_KERNEL_BUILD_CMD"
        (cd "$HUBBLE_KERNEL_DIR" && TARGET_CODENAME="$TARGET_CODENAME" bash -c "$HUBBLE_KERNEL_BUILD_CMD") \
            || ABORT "HubbleROM: custom kernel build failed"
        HUBBLE_KERNEL_OUT="${HUBBLE_KERNEL_OUT:-out/$TARGET_CODENAME}"
        # A relative HUBBLE_KERNEL_OUT is inside the kernel tree.
        [[ "$HUBBLE_KERNEL_OUT" == /* ]] || HUBBLE_KERNEL_OUT="$HUBBLE_KERNEL_DIR/$HUBBLE_KERNEL_OUT"
        HUBBLE_INSTALL_KERNEL_IMAGES "$HUBBLE_KERNEL_OUT"
        unset HUBBLE_KERNEL_DIR
        ;;
    *)
        ABORT "HubbleROM: unknown HUBBLE_KERNEL \"$HUBBLE_KERNEL\" (gmkernel|gmkernel-src|base|prebuilt|custom)"
        ;;
esac
unset -f HUBBLE_INSTALL_KERNEL_IMAGES
unset HUBBLE_GMK_FILE HUBBLE_GMK_SHA HUBBLE_GMK_DTBO HUBBLE_GMK_STATE
