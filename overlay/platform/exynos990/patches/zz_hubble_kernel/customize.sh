# shellcheck shell=bash disable=SC2034
# HubbleROM kernel slot. HUBBLE_KERNEL selects the kernel in the zip:
#
#   base      the base tree's extremekrnl module builds it (default; this
#             module does nothing)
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
    [ -s "$WORK_DIR/kernel/dtbo.img" ] || LOGW "HubbleROM: no dtbo.img provided, the zip will keep the device's current dtbo"
}

case "$HUBBLE_KERNEL" in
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
        ABORT "HubbleROM: unknown HUBBLE_KERNEL \"$HUBBLE_KERNEL\" (base|prebuilt|custom)"
        ;;
esac
unset -f HUBBLE_INSTALL_KERNEL_IMAGES
