#!/usr/bin/env bash
# Starts the modem on a GMKERNEL "modem gate" build and records what happens (macOS/Linux,
# adb, root). The phone boots normally with the modem off; this script switches it on. If
# the kernel crashes, the phone just reboots with the modem off again and the crash log is
# read back from pstore.
#   ./tools/modem-test.sh
# Writes modem-test-<date>.tar.gz. It holds the IMEI and the SIM's numbers: share it privately.
set -u
param=/sys/module/modem_main/parameters/start
out="modem-test-$(date +%Y%m%d-%H%M%S)"
command -v adb > /dev/null 2>&1 || { echo "adb not found: install platform-tools (macOS: brew install --cask android-platform-tools)"; exit 1; }
su_sh() { adb shell "su -c '$1'" < /dev/null; }

echo "waiting for the phone (USB debugging on)..."
adb wait-for-device
su_sh id | grep -q 'uid=0' || { echo "no root over adb: allow \"Shell\" in the root manager"; exit 1; }
su_sh "ls $param" | grep -q "^$param" || { echo "this kernel has no modem switch: flash the modem-gate zip"; exit 1; }
mkdir -p "$out"
adb shell uname -a < /dev/null > "$out/uname.txt" 2>&1
su_sh 'dmesg' > "$out/dmesg-before.txt" 2>&1
boot_before=$(adb shell cat /proc/sys/kernel/random/boot_id < /dev/null | tr -d '\r')

# streamed, so the last lines before a crash reach the PC
adb shell "su -c 'dmesg -w'" < /dev/null > "$out/dmesg-live.txt" 2>&1 &
dmesg_pid=$!
adb logcat -b radio -b main -b system -T 1 < /dev/null > "$out/logcat-live.txt" 2>&1 &
logcat_pid=$!
sleep 2

echo "switching the modem on; do not touch the phone for 90 s"
su_sh "echo 1 > $param"
sleep 90
kill "$dmesg_pid" "$logcat_pid" 2> /dev/null

echo "waiting for the phone in case it rebooted..."
adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed < /dev/null | tr -d '\r')" = 1 ]; do sleep 3; done
boot_after=$(adb shell cat /proc/sys/kernel/random/boot_id < /dev/null | tr -d '\r')
if [ "$boot_before" = "$boot_after" ]; then
    echo "result: no reboot" | tee "$out/result.txt"
else
    echo "result: the kernel crashed and the phone rebooted" | tee "$out/result.txt"
fi
# shellcheck disable=SC2016  # expands on the phone
su_sh 'for f in /sys/fs/pstore/*; do echo "== $f"; cat "$f"; done' > "$out/pstore.txt" 2>&1
su_sh 'dmesg' > "$out/dmesg-after.txt" 2>&1
su_sh 'ls -l /dev/umts* /dev/multipdp*' > "$out/dev-nodes.txt" 2>&1
su_sh 'cat /proc/interrupts; ip link; ls -l /sys/bus/pci/devices' > "$out/state.txt" 2>&1
adb shell getprop < /dev/null | grep -iE 'ril|gsm|radio|baseband|cbd' > "$out/getprop-ril.txt" 2>&1

tar czf "$out.tar.gz" "$out" && rm -rf "$out"
echo "done: $out.tar.gz (contains IMEI/SIM data: share it privately)"
