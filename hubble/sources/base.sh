# shellcheck shell=bash disable=SC2034
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later

# Profile "base": exactly the source firmware used by base/ (at the pinned
# commit: Galaxy S26+ SM-S947B, One UI 9, Exynos 2600). Known to boot on the
# S20 series; use it to tell HubbleROM bugs apart from One UI 9.5 port bugs.
source "$SRC_DIR/unica/configs/essi.base.sh" || return 1
HUBBLE_SOURCE_SSI="essi"
HUBBLE_ESSI_DONOR=""
# Shown in About phone (overlay/unica/mods/zz_hubble_settings).
HUBBLE_SOURCE_NAME="Galaxy S26+"
HUBBLE_SOURCE_MODEL="SM-S947B"
