# shellcheck shell=bash disable=SC2034
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later

# Profile "s26u": Galaxy S26 Ultra (SM-S948B, Snapdragon 8 Elite Gen 5),
# One UI 9.5 beta, ported to Exynos 990.
#
# The S26 Ultra system image is a QSSI (Qualcomm) build while our targets are
# Exynos. The base S26+ (SM-S947B, Exynos 2600, One UI 9) firmware is kept as
# an extra firmware: the base modules already read it from out/fw/SM-S947B_EUX
# and hubble's qssi_to_essi module copies the Exynos-only system parts from
# it. See docs/PORTING_NOTES.md.
#
# The beta is not on Samsung's servers, so it is imported by hand:
#   ./hubble.sh import-fw <beta zip> SM-S948B EUX
# which writes out/hubble/source-SM-S948B.env (read below).

# 1. Start from the base S26+ values: same generation (Android 17 / SDK 37),
#    already tuned for Exynos 990 by the base maintainers.
source "$SRC_DIR/unica/configs/essi.base.sh" || return 1
HUBBLE_ESSI_DONOR="$SOURCE_FIRMWARE"
HUBBLE_SOURCE_SSI="qssi"

# 2. Imported firmware (model/CSC/version from ./hubble.sh import-fw).
HUBBLE_SOURCE_MODEL="SM-S948B"
HUBBLE_SOURCE_NAME="Galaxy S26 Ultra"   # About phone (zz_hubble_settings)
HUBBLE_SOURCE_CSC="EUX"
HUBBLE_SOURCE_VERSION=""
if [ -f "${OUT_DIR:-$SRC_DIR/out}/hubble/source-$HUBBLE_SOURCE_MODEL.env" ]; then
    # shellcheck disable=SC1090
    source "${OUT_DIR:-$SRC_DIR/out}/hubble/source-$HUBBLE_SOURCE_MODEL.env"
fi

# The IMEI field is only used by samloader, which is never called for a beta
# (out/odin/<model>_<csc>/.downloaded already exists after import-fw).
SOURCE_FIRMWARE="$HUBBLE_SOURCE_MODEL/$HUBBLE_SOURCE_CSC/350330051234562"
SOURCE_FIRMWARE_VERSION="$HUBBLE_SOURCE_VERSION"
SOURCE_EXTRA_FIRMWARES=("$HUBBLE_ESSI_DONOR" ${SOURCE_EXTRA_FIRMWARES[@]+"${SOURCE_EXTRA_FIRMWARES[@]}"})

# 3. Values that differ between the S26 Ultra and the S26+.
#    VERIFY each one with `./hubble.sh inspect-source` after the first
#    extraction and update this file (see docs/PORTING_NOTES.md, table "s26u").
SOURCE_PLATFORM_SDK_VERSION=37          # One UI 9.5 = Android 17 (verify: ro.build.version.sdk)
SOURCE_PRODUCT_SHIPPING_API_LEVEL=36    # S26 series launched on Android 16
SOURCE_SUPER_GROUP_NAME="qti_dynamic_partitions"  # Qualcomm super group (verify)
