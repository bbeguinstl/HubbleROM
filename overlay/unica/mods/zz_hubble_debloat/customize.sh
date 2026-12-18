# shellcheck shell=bash disable=SC2034
# HubbleROM extra debloat.
#   light  only the base UN1CA/base-tree debloat (unica/debloat.sh); default
#   full   also removes hubble/debloat/full.list
# Entries missing from the current firmware are skipped, so the list can name
# apps from several One UI versions.

source "$SRC_DIR/hubble/lib.sh" || return 1
HUBBLE_LOAD_PROFILE || ABORT "HubbleROM: cannot load the source profile"

case "$HUBBLE_DEBLOAT" in
    light) LOG "- Debloat level: light (base list only)" ;;
    full)
        LOG "- Debloat level: full"
        while read -r PART FILE; do
            [ -n "$FILE" ] || continue
            if [ -e "$WORK_DIR/$PART/$FILE" ] || [ -L "$WORK_DIR/$PART/$FILE" ]; then
                DELETE_FROM_WORK_DIR "$PART" "$FILE"
            fi
        done < <(HUBBLE_READ_LIST "$SRC_DIR/hubble/debloat/full.list")
        unset PART FILE
        ;;
    *) ABORT "HubbleROM: unknown HUBBLE_DEBLOAT \"$HUBBLE_DEBLOAT\" (light|full)" ;;
esac
