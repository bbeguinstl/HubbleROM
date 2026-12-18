# shellcheck shell=bash disable=SC2034
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later

# Loads the source firmware profile named by HUBBLE_SOURCE.
# Sourced from unica/configs/essi.sh (inside the UN1CA build) and from hubble.sh.
HUBBLE_SOURCE="${HUBBLE_SOURCE:-s26u}"
if [ ! -f "$SRC_DIR/hubble/sources/$HUBBLE_SOURCE.sh" ]; then
    echo "HubbleROM: unknown source profile \"$HUBBLE_SOURCE\" (hubble/sources/)" >&2
    return 1
fi
# shellcheck disable=SC1090
source "$SRC_DIR/hubble/sources/$HUBBLE_SOURCE.sh" || return 1
