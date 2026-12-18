# shellcheck shell=bash disable=SC2034
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later

# HubbleROM: source firmware dispatcher for Exynos targets (essi).
# The original base file is kept next to this one as essi.base.sh by
# `./hubble.sh prepare`. The active profile is chosen with HUBBLE_SOURCE
# (hubble/sources/<profile>.sh); default: s26u.
source "$SRC_DIR/hubble/sources/select.sh" || return 1
