# shellcheck shell=bash
# HubbleROM OTA. The base's fotaagent module turns the stock FotaAgent into the
# ROM updater (manifest -> download descriptor -> download -> TWRP install; see
# docs/OTA.md). It defaults to the base author's releases; this module, which
# runs after it, points ro.unica.ota.manifest at HubbleROM's releases so a
# HubbleROM phone never offers a build of another ROM.
#
# HUBBLE_OTA_MANIFEST_URL overrides the URL; an empty value disables checks.

source "$SRC_DIR/hubble/lib.sh" || return 1

HUBBLE_OTA_URL="${HUBBLE_OTA_MANIFEST_URL-https://github.com/${HUBBLE_OTA_REPO:-bbeguinstl/HubbleROM}/releases/latest/download/ota-$TARGET_CODENAME.json}"
SET_PROP "system" "ro.unica.ota.manifest" "$HUBBLE_OTA_URL"
LOG "- HubbleROM update manifest: ${HUBBLE_OTA_URL:-(disabled)}"

# The updater only installs zips signed by a key in otacerts.zip. The base's
# fotaagent module put the AOSP test key there; with HubbleROM's own key
# (security/rom_ota.*, copied by hubble.sh from outside the repository; the zip
# is signed with it by patches/base/0003) its certificate replaces it.
HUBBLE_OTA_CERT="$SRC_DIR/security/rom_ota.x509.pem"
if [ -f "$HUBBLE_OTA_CERT" ] && [ -f "$SRC_DIR/security/rom_ota.pk8" ]; then
    HUBBLE_OTA_TMP="$(mktemp -d)"
    cp "$HUBBLE_OTA_CERT" "$HUBBLE_OTA_TMP/rom_ota.x509.pem"
    touch -d "2009-01-01 00:00:00" "$HUBBLE_OTA_TMP/rom_ota.x509.pem"
    (cd "$HUBBLE_OTA_TMP" && zip -q -X -D "otacerts.zip" "rom_ota.x509.pem") || \
        ABORT "Failed to create otacerts.zip"
    mkdir -p "$WORK_DIR/system/system/etc/security"
    mv -f "$HUBBLE_OTA_TMP/otacerts.zip" "$WORK_DIR/system/system/etc/security/otacerts.zip"
    rm -rf "$HUBBLE_OTA_TMP"
    SET_METADATA "system" "system/etc/security/otacerts.zip" 0 0 644 "u:object_r:system_file:s0"
    LOG "- otacerts.zip: HubbleROM OTA key"
else
    LOGW "HubbleROM: no OTA key (./hubble.sh ota key); updates are signed with the public AOSP test key, do not publish OTAs widely"
fi
unset HUBBLE_OTA_URL HUBBLE_OTA_CERT HUBBLE_OTA_TMP
