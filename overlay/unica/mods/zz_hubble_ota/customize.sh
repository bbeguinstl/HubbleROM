# shellcheck shell=bash
# HubbleROM OTA. The base's fotaagent module turns the stock FotaAgent into the
# ROM updater (manifest -> download descriptor -> download -> TWRP install; see
# docs/OTA.md). It defaults to the base author's releases; this module, which
# runs after it, points ro.unica.ota.manifest at HubbleROM's releases so a
# HubbleROM phone never offers a build of another ROM.
#
# HUBBLE_OTA_MANIFEST_URL overrides the URL; an empty value disables checks.

source "$SRC_DIR/hubble/lib.sh" || return 1

HUBBLE_OTA_URL="${HUBBLE_OTA_MANIFEST_URL-https://github.com/bbeguinstl/HubbleROM/releases/latest/download/ota-$TARGET_CODENAME.json}"
SET_PROP "system" "ro.unica.ota.manifest" "$HUBBLE_OTA_URL"
LOG "- HubbleROM update manifest: ${HUBBLE_OTA_URL:-(disabled)}"
# The updater only installs zips signed by the key in otacerts.zip. Outside an
# official build that is the public AOSP test key (docs/OTA.md, "Signing").
LOGW "HubbleROM: updates are signed with the public AOSP test key; do not publish OTAs widely until HubbleROM has its own key"
unset HUBBLE_OTA_URL
