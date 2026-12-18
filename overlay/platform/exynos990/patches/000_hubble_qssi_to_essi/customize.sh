# shellcheck shell=bash disable=SC2034
# HubbleROM: QSSI (S26 Ultra) -> ESSI (Exynos 990) system bridge.
#
# Runs first among the platform patches, so every base module sees a system
# that already carries the Exynos-only libraries/HAL glue it expects.
# Inputs:
#   hubble/ssi/essi_import.list  curated "<partition> <path>" entries (preferred)
#   hubble/ssi/qssi_remove.list  Qualcomm-only entries to delete (optional)
# With an empty import list the module falls back to AUTO mode: it imports
# every native library/binary/VINTF/init/permission file that exists only in
# the donor. AUTO is a first-boot heuristic, not a final answer: review
# out/hubble/ssi-diff/ and curate the list (docs/PORTING_NOTES.md).

source "$SRC_DIR/hubble/lib.sh" || return 1
HUBBLE_LOAD_PROFILE || ABORT "HubbleROM: cannot load the source profile"

if [[ "$HUBBLE_SOURCE_SSI" != "qssi" ]]; then
    LOG "- Source is ESSI, nothing to bridge"
    return 0
fi
[ -n "$HUBBLE_ESSI_DONOR" ] || ABORT "HubbleROM: QSSI source without an ESSI donor (hubble/sources/$HUBBLE_SOURCE.sh)"

HUBBLE_DONOR_ID="$(HUBBLE_FW_ID "$HUBBLE_ESSI_DONOR")"
HUBBLE_DONOR_DIR="$(HUBBLE_FW_PATH "$HUBBLE_ESSI_DONOR")"
[ -d "$HUBBLE_DONOR_DIR/system/system" ] || ABORT "HubbleROM: donor not extracted: ${HUBBLE_DONOR_DIR//$SRC_DIR\//}"

HUBBLE_SSI_OUT="$OUT_DIR/hubble/ssi-diff"
mkdir -p "$HUBBLE_SSI_OUT"

# Always refresh the diff, so the report matches this build.
(cd "$WORK_DIR/system" && find . \( -type f -o -type l \) | sed 's|^\./||' | LC_ALL=C sort) > "$HUBBLE_SSI_OUT/source.txt"
(cd "$HUBBLE_DONOR_DIR/system" && find . \( -type f -o -type l \) | sed 's|^\./||' | LC_ALL=C sort) > "$HUBBLE_SSI_OUT/donor.txt"
LC_ALL=C comm -13 "$HUBBLE_SSI_OUT/source.txt" "$HUBBLE_SSI_OUT/donor.txt" > "$HUBBLE_SSI_OUT/essi_only.txt"
LC_ALL=C comm -23 "$HUBBLE_SSI_OUT/source.txt" "$HUBBLE_SSI_OUT/donor.txt" > "$HUBBLE_SSI_OUT/qssi_only.txt"
grep -E '^system/(lib|lib64|bin|etc/vintf|etc/init|etc/permissions|framework)/' "$HUBBLE_SSI_OUT/essi_only.txt" \
    > "$HUBBLE_SSI_OUT/essi_only_native.txt" || true

HUBBLE_IMPORT_LIST="$SRC_DIR/hubble/ssi/essi_import.list"
HUBBLE_IMPORTS=()
while read -r PART FILE; do
    [ -n "$FILE" ] && HUBBLE_IMPORTS+=("$PART $FILE")
done < <(HUBBLE_READ_LIST "$HUBBLE_IMPORT_LIST")

if [ "${#HUBBLE_IMPORTS[@]}" -eq 0 ]; then
    LOGW "HubbleROM: hubble/ssi/essi_import.list is empty, using AUTO mode ($(wc -l < "$HUBBLE_SSI_OUT/essi_only_native.txt") files)"
    while read -r FILE; do
        HUBBLE_IMPORTS+=("system $FILE")
    done < "$HUBBLE_SSI_OUT/essi_only_native.txt"
fi

HUBBLE_COUNT=0
for ENTRY in "${HUBBLE_IMPORTS[@]}"; do
    PART="${ENTRY%% *}"
    FILE="${ENTRY#* }"
    ADD_TO_WORK_DIR "$HUBBLE_DONOR_ID" "$PART" "$FILE" || ABORT "HubbleROM: failed to import $PART/$FILE"
    HUBBLE_COUNT=$((HUBBLE_COUNT + 1))
done
LOG "- Imported $HUBBLE_COUNT ESSI entries from $HUBBLE_DONOR_ID"

while read -r PART FILE; do
    [ -n "$FILE" ] || continue
    DELETE_FROM_WORK_DIR "$PART" "$FILE" || ABORT "HubbleROM: failed to delete $PART/$FILE"
done < <(HUBBLE_READ_LIST "$SRC_DIR/hubble/ssi/qssi_remove.list")

printf '%s\n' "${HUBBLE_IMPORTS[@]}" > "$HUBBLE_SSI_OUT/imported.txt"
unset HUBBLE_DONOR_ID HUBBLE_DONOR_DIR HUBBLE_SSI_OUT HUBBLE_IMPORT_LIST HUBBLE_IMPORTS HUBBLE_COUNT ENTRY PART FILE
