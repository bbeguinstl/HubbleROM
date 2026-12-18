# shellcheck shell=bash disable=SC2034
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later

# HubbleROM installer customization. Sourced (in a subshell) by
# scripts/internal/build_flashable_zip.sh through
# target/<codename>/installer/customize.sh, after the updater-script exists.
#
# Adds the volume-key menu and makes the kernel images (boot/dtbo/dtbo_lte)
# conditional on the "kernel" answer. Recovery-side files live in hubble/ in
# the zip.

HUBBLE_SCRIPT="$TMP_DIR/META-INF/com/google/android/updater-script"
[ -f "$HUBBLE_SCRIPT" ] || { LOGE "HubbleROM: updater-script not found"; exit 1; }

if [ ! -f "$TMP_DIR/boot.img" ]; then
    LOG "- No boot.img in the zip, skipping the kernel option"
    return 0 2> /dev/null || exit 0
fi

mkdir -p "$TMP_DIR/hubble"
cp -a "$SRC_DIR/hubble/installer/keycheck.sh" "$SRC_DIR/hubble/installer/install.prop" "$TMP_DIR/hubble/"

python3 - "$HUBBLE_SCRIPT" << 'PYEOF' || exit 1
import re, sys

path = sys.argv[1]
lines = open(path).read().split("\n")

menu = [
    '',
    '# --- HubbleROM install options ---',
    'package_extract_file("hubble/install.prop", "/tmp/hubble_install.prop");',
    'package_extract_file("hubble/keycheck.sh", "/tmp/hubble_keycheck.sh");',
    'set_metadata("/tmp/hubble_keycheck.sh", "uid", 0, "gid", 0, "mode", 0755);',
    'ui_print(" ");',
    'ui_print("HubbleROM: install the HubbleROM kernel?");',
    'ui_print("  Vol+ = yes (recommended)");',
    'ui_print("  Vol- = keep the kernel already on the phone");',
    'ui_print("  No key in 10 seconds = yes");',
    'run_program("/sbin/sh", "/tmp/hubble_keycheck.sh");',
    'ui_print("Kernel: " + file_getprop("/tmp/hubble_install.prop", "kernel"));',
    'ui_print(" ");',
    '',
]
cond = 'file_getprop("/tmp/hubble_install.prop", "kernel") != "keep"'
kernel_img = re.compile(r'package_extract_file\("(boot|dtbo|dtbo_lte)\.img"')

out, inserted, wrapped = [], False, 0
for line in lines:
    if not inserted and "--- Start patching dynamic partitions ---" in line:
        out.extend(menu)
        inserted = True
    # Only lines writing straight to a partition: the /tmp copies used by
    # helper scripts must stay unconditional.
    if kernel_img.search(line) and "/tmp/" not in line and line.rstrip().endswith(";"):
        indent = line[: len(line) - len(line.lstrip())]
        line = f"{indent}if {cond} then {line.strip()} endif;"
        wrapped += 1
    out.append(line)

if not inserted:
    sys.exit("HubbleROM: anchor for the install menu not found in updater-script")
if wrapped == 0:
    sys.exit("HubbleROM: no kernel image line found to make conditional")
open(path, "w").write("\n".join(out))
print(f"HubbleROM: install menu added, {wrapped} kernel line(s) made conditional")
PYEOF
