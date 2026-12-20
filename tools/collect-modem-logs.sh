#!/usr/bin/env bash
# Collects what the kernel modem/Wi-Fi port needs from a phone over adb (root required:
# KernelSU/sKernelSU/Magisk). Run on the PC with the phone connected, once on the kernel
# where SIM/data work (the ROM's own kernel) and once on GMKERNEL:
#   ./tools/collect-modem-logs.sh stock
#   ./tools/collect-modem-logs.sh gmkernel
# Writes modem-logs-<label>-<date>.tar.gz. It holds the IMEI and the SIM's numbers:
# send it privately (not in a public issue).
set -u
label="${1:-phone}"
out="modem-logs-$label-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$out"
command -v adb > /dev/null 2>&1 || { echo "adb not found (Windows: use adb.exe from platform-tools)"; exit 1; }
adb wait-for-device
su_sh() { adb shell "su -c '$1'" ; }

su_sh 'dmesg' > "$out/dmesg.txt" 2>&1
adb logcat -b all -d > "$out/logcat-all.txt" 2>&1
adb logcat -b radio -d > "$out/logcat-radio.txt" 2>&1
adb shell getprop > "$out/getprop.txt" 2>&1
adb shell uname -a > "$out/uname.txt" 2>&1
su_sh 'cat /proc/cmdline' > "$out/cmdline.txt" 2>&1
su_sh 'ls -l /dev/umts* /dev/oem* /dev/spidev* /dev/mbim* /dev/nr_* 2>&1; ls -l /dev/block/by-name/ 2>&1' > "$out/dev-nodes.txt" 2>&1
su_sh 'ip -d link; ip addr; ip route; ip rule' > "$out/net.txt" 2>&1
su_sh 'ps -A -o PID,USER,NAME,ARGS' > "$out/ps.txt" 2>&1
su_sh 'cat /proc/interrupts' > "$out/interrupts.txt" 2>&1
su_sh 'lspci -vvv 2>&1 || ls -lR /sys/bus/pci/devices/ 2>&1' > "$out/pci.txt" 2>&1
su_sh 'cat /vendor/etc/init/*.rc /vendor/etc/init/hw/*.rc 2>/dev/null' > "$out/vendor-init-rc.txt" 2>&1
su_sh 'ls -lR /sys/class/net/ /sys/devices/platform/ 2>/dev/null | head -n 4000' > "$out/sysfs.txt" 2>&1
su_sh 'cat /proc/device-tree/model; ls /proc/device-tree/' > "$out/dt.txt" 2>&1
adb shell dumpsys telephony.registry > "$out/telephony-registry.txt" 2>&1
adb shell dumpsys wifi > "$out/dumpsys-wifi.txt" 2>&1

tar czf "$out.tar.gz" "$out" && rm -rf "$out"
echo "done: $out.tar.gz (contains IMEI/SIM data: share it privately)"
