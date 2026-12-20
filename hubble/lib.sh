# shellcheck shell=bash disable=SC2034
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later

# Shared helpers for HubbleROM modules. Sourced from module customize.sh files,
# which run inside the UN1CA build (SRC_DIR, OUT_DIR, WORK_DIR, FW_DIR set).

# The UN1CA config file only keeps the variables it knows, so HUBBLE_* values
# from the source profile are re-read here in a subshell and exported back.
HUBBLE_LOAD_PROFILE()
{
    local vars
    vars="$(
        set +u
        # shellcheck disable=SC1091
        source "$SRC_DIR/hubble/sources/select.sh" > /dev/null || exit 1
        printf 'HUBBLE_SOURCE_SSI=%q\n' "${HUBBLE_SOURCE_SSI:-essi}"
        printf 'HUBBLE_ESSI_DONOR=%q\n' "${HUBBLE_ESSI_DONOR:-}"
        printf 'HUBBLE_SOURCE_NAME=%q\n' "${HUBBLE_SOURCE_NAME:-}"
        printf 'HUBBLE_SOURCE_MODEL=%q\n' "${HUBBLE_SOURCE_MODEL:-}"
    )" || return 1
    eval "$vars"
    HUBBLE_KERNEL="${HUBBLE_KERNEL:-base}"
    HUBBLE_DEBLOAT="${HUBBLE_DEBLOAT:-light}"
}

# "SM-S947B/EUX/350..." -> "SM-S947B/EUX" (the form ADD_TO_WORK_DIR accepts)
HUBBLE_FW_ID()
{
    cut -d "/" -f 1-2 <<< "$1"
}

# "SM-S947B/EUX/350..." -> "$FW_DIR/SM-S947B_EUX"
HUBBLE_FW_PATH()
{
    echo "$FW_DIR/$(cut -d "/" -f 1 <<< "$1")_$(cut -d "/" -f 2 <<< "$1")"
}

# Reads a list file: strips comments/blank lines, prints "<partition> <path>".
HUBBLE_READ_LIST()
{
    [ -f "$1" ] || return 0
    sed -e 's/#.*//' -e 's/[[:space:]]\+$//' -e '/^[[:space:]]*$/d' "$1"
}
