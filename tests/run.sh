#!/usr/bin/env bash
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Offline checks for HubbleROM: no base/, no firmware, no network.
#   - every overlay XML parses, every artwork file decodes
#   - hubble/setupwizard/welcome.tsv is well formed
#   - zz_hubble_settings and zz_hubble_setupwizard run against mock decoded APKs,
#     twice (the second run is an incremental build)
# The UN1CA helpers the modules call are stubbed. This proves the scripts do what
# they claim on inputs shaped like the real APKs; it does not prove the real APKs
# have those shapes. Usage: tests/run.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAILS=0

pass() { echo "ok   $*"; }
fail() { echo "FAIL $*"; FAILS=$((FAILS + 1)); }
check() { # check <description> <command...>
    local d="$1"; shift
    if "$@"; then pass "$d"; else fail "$d"; fi
}

# ------------------------------------------------------------------ assets --

xml_ok=true
while IFS= read -r f; do
    python3 -I -c 'import sys, xml.dom.minidom; xml.dom.minidom.parse(sys.argv[1])' "$f" 2> /dev/null || {
        echo "     bad XML: $f"; xml_ok=false; }
done < <(find "$ROOT/overlay" -name '*.xml' -type f)
check "overlay XML files parse" $xml_ok

if python3 -I -c 'import PIL' 2> /dev/null; then
    img_ok=true
    while IFS= read -r f; do
        python3 -I -c 'import sys; from PIL import Image; Image.open(sys.argv[1]).load()' "$f" 2> /dev/null || {
            echo "     bad image: $f"; img_ok=false; }
    done < <(find "$ROOT/overlay" -type f \( -name '*.webp' -o -name '*.png' -o -name '*.jpg' \))
    check "overlay images decode" $img_ok
else
    echo "skip overlay images (python3-pil not installed)"
fi

tsv="$ROOT/hubble/setupwizard/welcome.tsv"
check "welcome.tsv: two tab-separated columns" \
    test -z "$(awk -F '\t' '!/^#/ && NF != 2' "$tsv")"
check "welcome.tsv: no duplicate locales" \
    test -z "$(awk -F '\t' '!/^#/ { print $1 }' "$tsv" | sort | uniq -d)"
check "welcome.tsv: has en and pt" \
    test "$(awk -F '\t' '$1 == "en" || $1 == "pt"' "$tsv" | wc -l)" -eq 2

# ---------------------------------------------------------- module harness --

stubs()
{
    cat << 'EOF'
LOG() { echo "LOG $*"; }
LOGW() { echo "WARN $*"; }
LOG_STEP_IN() { echo "IN $*"; }
LOG_STEP_OUT() { :; }
ABORT() { echo "ABORT $*"; exit 1; }
DECODE_APK() { :; }
SET_PROP() { echo "SET_PROP $*"; }
SET_METADATA() { echo "SET_METADATA $*"; }
SET_FLOATING_FEATURE_CONFIG() { echo "SFF $*"; }
SMALI_PATCH() { sed -i "s/$6/$7/" "$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk/$3"; echo "SMALI $3"; }
EOF
}

run_module() # run_module <module dir> <log> [VAR=value...]
{
    local mod="$1" log="$2"; shift 2
    env "$@" SRC_DIR="$TMP/src" APKTOOL_DIR="$TMP/apk" WORK_DIR="$TMP/work" MODPATH="$mod" \
        bash -c 'set -u; source "$1"; source "$MODPATH/customize.sh"' _ "$TMP/stubs.sh" > "$log" 2>&1
}

stubs > "$TMP/stubs.sh"
mkdir -p "$TMP/src/hubble/sources" "$TMP/src/hubble/setupwizard" "$TMP/work"
cp "$ROOT/hubble/lib.sh" "$TMP/src/hubble/"
cp "$tsv" "$TMP/src/hubble/setupwizard/"
printf 'HUBBLE_SOURCE_NAME="Galaxy S26 Ultra"\nHUBBLE_SOURCE_MODEL=SM-S948B\n' > "$TMP/src/hubble/sources/select.sh"

# --------------------------------------------------------- zz_hubble_kernel --

K="$TMP/gmk"; mkdir -p "$K/files/y2slte"
printf 'BOOT' > "$K/files/y2slte/boot.img"; printf 'DTBO' > "$K/files/y2slte/dtbo.img"
(cd "$K" && zip -q -r "$TMP/gmk.zip" files)
gmk_sha=$(sha256sum "$TMP/gmk.zip" | cut -d ' ' -f 1)
KM="$ROOT/overlay/platform/exynos990/patches/zz_hubble_kernel"
gmk_env=(OUT_DIR="$TMP/out" HUBBLE_KERNEL=gmkernel HUBBLE_TARGET=y2slte TARGET_CODENAME=y2s
    HUBBLE_GMKERNEL_URL="file://$TMP/gmk.zip" HUBBLE_GMKERNEL_SHA256="$gmk_sha")
for pass_no in 1 2; do
    log="$TMP/kernel$pass_no.log"
    if run_module "$KM" "$log" "${gmk_env[@]}" && ! grep -q ABORT "$log"; then
        pass "zz_hubble_kernel gmkernel run $pass_no"
    else
        fail "zz_hubble_kernel gmkernel run $pass_no"; sed 's/^/     /' "$log"
    fi
done
check "kernel: boot.img shipped" grep -qx BOOT "$TMP/work/kernel/boot.img"
check "kernel: dtbo shipped as dtbo_lte.img only" \
    bash -c "grep -qx DTBO '$TMP/work/kernel/dtbo_lte.img' && [ ! -e '$TMP/work/kernel/dtbo.img' ]"
check "kernel: cached zip not downloaded again" bash -c "! grep -q Downloading '$TMP/kernel2.log'"
run_module "$KM" "$TMP/kernel-bad.log" "${gmk_env[@]}" HUBBLE_GMKERNEL_SHA256=0000 || true
check "kernel: wrong SHA-256 aborts" grep -q 'SHA-256 mismatch' "$TMP/kernel-bad.log"
run_module "$KM" "$TMP/kernel-5g.log" "${gmk_env[@]}" HUBBLE_TARGET=y2s || true
check "kernel: gmkernel refuses other targets" grep -q 'builds for y2slte and z3s only' "$TMP/kernel-5g.log"
K3="$TMP/gmk3"; mkdir -p "$K3/files/z3s"
printf 'BOOT3' > "$K3/files/z3s/boot.img"; printf 'DTBO3' > "$K3/files/z3s/dtbo.img"
(cd "$K3" && zip -q -r "$TMP/gmk3.zip" files)
rm -rf "$TMP/work/kernel"
run_module "$KM" "$TMP/kernel-z3s.log" OUT_DIR="$TMP/out3" HUBBLE_KERNEL=gmkernel HUBBLE_TARGET=z3s \
    TARGET_CODENAME=z3s HUBBLE_GMKERNEL_URL="file://$TMP/gmk3.zip" \
    HUBBLE_GMKERNEL_SHA256="$(sha256sum "$TMP/gmk3.zip" | cut -d ' ' -f 1)" || true
check "kernel: z3s boot.img shipped" grep -qx BOOT3 "$TMP/work/kernel/boot.img"
check "kernel: z3s dtbo shipped as dtbo.img" \
    bash -c "grep -qx DTBO3 '$TMP/work/kernel/dtbo.img' && [ ! -e '$TMP/work/kernel/dtbo_lte.img' ]"
check "kernel: z3s warns it never booted" grep -q 'NEVER booted' "$TMP/kernel-z3s.log"
check "kernel: z3s default URL points at its own build" \
    grep -q 'HUBBLE_GMK_FILE="z3s/GMKERNEL-z3s-' "$ROOT/overlay/platform/exynos990/patches/zz_hubble_kernel/customize.sh"

# gmkernel-src: a fake GMKERNEL repo whose build.sh puts its files in the images.
G="$TMP/fakegmk"; mkdir -p "$G"
git -C "$G" init -q -b exynos990-mainline-7
printf 'v1\n' > "$G/version"
cat > "$G/build.sh" << 'EOF'
#!/bin/bash
set -e
[ "$1" = -m ] && [ "$3" = -k ] && [ "$4" = --no-zip ] || exit 2
mkdir -p "build/out/$2"
cat version > "build/out/$2/boot.img"
printf 'DTBO-%s' "$2" > "build/out/$2/dtbo.img"
EOF
chmod +x "$G/build.sh"
git -C "$G" add -A
git -C "$G" -c user.name=Edu -c user.email=edu@example.invalid commit -q -m base
GP="$TMP/src/hubble/kernel/gmkernel/z3s"; mkdir -p "$GP"
git -C "$G" checkout -q -b pincula
printf 'v1\npincula\n' > "$G/version"
git -C "$G" -c user.name=Pincula -c user.email=pincula@example.invalid commit -q -am "z3s: fix"
git -C "$G" format-patch -q -1 -o "$GP"
git -C "$G" checkout -q exynos990-mainline-7
gsrc_env=(OUT_DIR="$TMP/out4" HUBBLE_KERNEL=gmkernel-src HUBBLE_TARGET=z3s TARGET_CODENAME=z3s
    HUBBLE_GMKERNEL_REPO="$G")
rm -rf "$TMP/work/kernel"
for pass_no in 1 2; do
    log="$TMP/kernel-src$pass_no.log"
    if run_module "$KM" "$log" "${gsrc_env[@]}" && ! grep -q ABORT "$log"; then
        pass "kernel: gmkernel-src run $pass_no"
    else
        fail "kernel: gmkernel-src run $pass_no"; sed 's/^/     /' "$log"
    fi
    check "kernel: gmkernel-src run $pass_no applies the patch once" \
        test "$(cat "$TMP/work/kernel/boot.img")" = "$(printf 'v1\npincula')"
done
check "kernel: gmkernel-src keeps the patch author" \
    test "$(git -C "$TMP/out4/hubble/gmkernel-src" log -1 --format=%an)" = Pincula
check "kernel: gmkernel-src ships dtbo.img for the z3s" grep -qx DTBO-z3s "$TMP/work/kernel/dtbo.img"
printf 'v2\n' > "$G/version"
git -C "$G" -c user.name=Edu -c user.email=edu@example.invalid commit -q -am "upstream moves"
run_module "$KM" "$TMP/kernel-src-bad.log" "${gsrc_env[@]}" || true
check "kernel: gmkernel-src aborts on a patch that no longer applies" \
    grep -q 'kernel patch does not apply' "$TMP/kernel-src-bad.log"
run_module "$KM" "$TMP/kernel-src-5g.log" "${gsrc_env[@]}" HUBBLE_TARGET=y2s || true
check "kernel: gmkernel-src refuses boards GMKERNEL lacks" grep -q 'y2slte and z3s only' "$TMP/kernel-src-5g.log"
rm -rf "$GP"

# ------------------------------------------------------------ zz_hubble_ota --

OM="$ROOT/overlay/unica/mods/zz_hubble_ota"
run_module "$OM" "$TMP/ota.log" TARGET_CODENAME=y2s || true
check "ota: manifest points at HubbleROM releases" \
    grep -q 'SET_PROP system ro.unica.ota.manifest https://github.com/bbeguinstl/HubbleROM/releases/latest/download/ota-y2s.json' "$TMP/ota.log"
run_module "$OM" "$TMP/ota-off.log" TARGET_CODENAME=y2s HUBBLE_OTA_MANIFEST_URL= || true
check "ota: empty URL disables checks" grep -q 'manifest: (disabled)' "$TMP/ota-off.log"
run_module "$OM" "$TMP/ota-z3s.log" TARGET_CODENAME=z3s HUBBLE_OTA_REPO=someone/fork || true
check "ota: manifest follows the device and HUBBLE_OTA_REPO" \
    grep -q 'ro.unica.ota.manifest https://github.com/someone/fork/releases/latest/download/ota-z3s.json' "$TMP/ota-z3s.log"
check "ota: test key warned without a ROM key" grep -q 'no OTA key' "$TMP/ota.log"
check "ota: otacerts untouched without a ROM key" test ! -e "$TMP/work/system/system/etc/security/otacerts.zip"

# ./hubble.sh ota key, then the module with that key.
KEYS="$TMP/keys"
if command -v openssl > /dev/null 2>&1; then
    check "ota key: created" env HUBBLE_OTA_KEY_DIR="$KEYS" "$ROOT/hubble.sh" ota key
    check "ota key: pk8 is PKCS#8 DER" openssl pkey -inform DER -in "$KEYS/hubble_ota.pk8" -noout
    check "ota key: certificate is RSA 4096" \
        sh -c "openssl x509 -in '$KEYS/hubble_ota.x509.pem' -noout -text | grep -q '4096 bit'"
    check "ota key: private key not world-readable" test "$(stat -c %a "$KEYS/hubble_ota.pk8")" = 600
    fp1=$(sha256sum "$KEYS/hubble_ota.pk8")
    env HUBBLE_OTA_KEY_DIR="$KEYS" "$ROOT/hubble.sh" ota key > /dev/null 2>&1
    check "ota key: second run keeps the key" test "$(sha256sum "$KEYS/hubble_ota.pk8")" = "$fp1"
    check "ota key: refused inside the repository" \
        sh -c "! env HUBBLE_OTA_KEY_DIR='$ROOT/out/testkeys' '$ROOT/hubble.sh' ota key > /dev/null 2>&1"
    mkdir -p "$TMP/src/security"
    cp "$KEYS/hubble_ota.pk8" "$TMP/src/security/rom_ota.pk8"
    cp "$KEYS/hubble_ota.x509.pem" "$TMP/src/security/rom_ota.x509.pem"
    run_module "$OM" "$TMP/ota-key.log" TARGET_CODENAME=y2s || true
    oc="$TMP/work/system/system/etc/security/otacerts.zip"
    check "ota: otacerts.zip holds the ROM certificate" \
        sh -c "unzip -p '$oc' rom_ota.x509.pem | cmp -s - '$KEYS/hubble_ota.x509.pem'"
    check "ota: otacerts.zip metadata set" grep -q 'SET_METADATA system system/etc/security/otacerts.zip' "$TMP/ota-key.log"
    check "ota: no test-key warning with a ROM key" sh -c "! grep -q 'no OTA key' '$TMP/ota-key.log'"
    rm -rf "$TMP/src/security" "$TMP/work/system"
else
    echo "skip ota key tests (no openssl)"
fi

# ------------------------------------------------------------------ devices --

st() { env -u HUBBLE_KERNEL -u HUBBLE_TARGET "$@" "$ROOT/hubble.sh" status 2> /dev/null | sed -n 's/^kernel: *//p'; }
check "devices: y2slte defaults to gmkernel" test "$(st HUBBLE_TARGET=y2slte)" = gmkernel
check "devices: z3s defaults to the base kernel" test "$(st HUBBLE_TARGET=z3s)" = base
check "devices: HUBBLE_KERNEL still overrides" test "$(st HUBBLE_TARGET=z3s HUBBLE_KERNEL=prebuilt)" = prebuilt
check "devices: z3s installer hook" grep -q 'hubble/installer/apply.sh' "$ROOT/overlay/target/z3s/installer/customize.sh"
for d in y2slte z3s; do
    check "devices: docs/devices/$d.md listed in DEVICES.md" grep -q "devices/$d.md" "$ROOT/docs/DEVICES.md"
done

# ------------------------------------------------------- zz_hubble_settings --

S="$TMP/apk/system/priv-app/SecSettings/SecSettings.apk"
G="smali_classes3/com/samsung/android/settings/deviceinfo/aboutphone/ModelNameGetter.smali"
mkdir -p "$S/res/values" "$S/res/values-pt-rBR" "$S/res/xml" "$(dirname "$S/$G")"
printf '<resources>\n<string name="unica_settings_title">UN1CA Settings</string>\n<string name="unica_spoof_settings_title">UN1CA spoof</string>\n</resources>\n' \
    > "$S/res/values/strings.xml"
printf '<resources>\n<string name="unica_settings_title">Configurações UN1CA</string>\n</resources>\n' \
    > "$S/res/values-pt-rBR/strings.xml"
printf '<resources>\n<color name="sec_dashboard_unica_color">#95b9db</color>\n</resources>\n' > "$S/res/values/colors.xml"
printf '<?xml version="1.0" encoding="utf-8"?>\n<PreferenceScreen android:title="@string/x"\n  xmlns:android="http://schemas.android.com/apk/res/android" xmlns:settings="http://schemas.android.com/apk/res-auto">\n    <Preference android:key="one_ui" settings:controller="com.samsung.android.settings.deviceinfo.softwareinfo.OneUIVersionPreferenceController" />\n</PreferenceScreen>\n' \
    > "$S/res/xml/sec_software_info.xml"
printf '.method public getModelName()Ljava/lang/String;\n    const-string v0, "ro.boot.em.model"\n.end method\n' > "$S/$G"

M="$ROOT/overlay/unica/mods/zz_hubble_settings"
for pass_no in 1 2; do
    log="$TMP/settings$pass_no.log"
    if run_module "$M" "$log" && ! grep -q ABORT "$log"; then
        pass "zz_hubble_settings run $pass_no"
    else
        fail "zz_hubble_settings run $pass_no"; sed 's/^/     /' "$log"
    fi
done
check "settings: title renamed (en)" grep -q '>Hubble Settings<' "$S/res/values/strings.xml"
check "settings: title renamed (pt-BR)" grep -q '>Configurações Hubble<' "$S/res/values-pt-rBR/strings.xml"
check "settings: feature strings untouched" grep -q '>UN1CA spoof<' "$S/res/values/strings.xml"
check "settings: icon color" grep -q '#ff1d63ed' "$S/res/values/colors.xml"
check "settings: model number prop" grep -q '"ro.hubble.about.model"' "$S/$G"
check "settings: brand name set" grep -q 'SFF SEC_FLOATING_FEATURE_SETTINGS_CONFIG_BRAND_NAME Galaxy S26 Ultra' "$TMP/settings1.log"
check "settings: one artwork preference after two runs" \
    test "$(grep -c hubble_software_info_art "$S/res/xml/sec_software_info.xml")" -eq 1
check "settings: logo copied (light and dark)" \
    test -f "$S/res/drawable-nodpi/custom_rom_logo.webp" -a -f "$S/res/drawable-night-nodpi/custom_rom_logo.webp"
run_module "$M" "$TMP/settings-real.log" HUBBLE_ABOUT_DEVICE=real || true
check "settings: HUBBLE_ABOUT_DEVICE=real skips About phone" \
    bash -c "grep -q 'real device' '$TMP/settings-real.log' && ! grep -q SFF '$TMP/settings-real.log'"

# ---------------------------------------------------- zz_hubble_setupwizard --

W="$TMP/apk/system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk"
mkw() { mkdir -p "$W/res/$1"; printf '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <string name="intro_welcome">%s</string>\n    <string name="other">Welcome back</string>\n</resources>\n' "$2" > "$W/res/$1/strings.xml"; }
mkw values 'Welcome!'
mkw values-pt-rBR 'Bem-vindo!'
mkw values-tr 'Hoş geldiniz!'
mkw values-zh-rCN-v34 '欢迎'
mkw values-b+sr+Latn 'Dobrodošli'
mkw values-xx 'Xx'

M="$ROOT/overlay/unica/mods/zz_hubble_setupwizard"
for pass_no in 1 2; do
    log="$TMP/suw$pass_no.log"
    if run_module "$M" "$log" && grep -q 'Setup wizard welcome text: intro_welcome' "$log"; then
        pass "zz_hubble_setupwizard run $pass_no"
    else
        fail "zz_hubble_setupwizard run $pass_no"; sed 's/^/     /' "$log"
    fi
done
check "setupwizard: en" grep -q '>Welcome to HubbleROM<' "$W/res/values/strings.xml"
check "setupwizard: pt-BR" grep -q '>Bem-vindo ao HubbleROM<' "$W/res/values-pt-rBR/strings.xml"
check "setupwizard: apostrophe escaped (tr)" grep -qF ">HubbleROM\\'a hoş geldiniz<" "$W/res/values-tr/strings.xml"
check "setupwizard: -v34 qualifier (zh-rCN)" grep -q '>欢迎使用 HubbleROM<' "$W/res/values-zh-rCN-v34/strings.xml"
check "setupwizard: b+sr+Latn" grep -q '>Dobro došli u HubbleROM<' "$W/res/values-b+sr+Latn/strings.xml"
check "setupwizard: unknown locale falls back to English" grep -q '>Welcome to HubbleROM<' "$W/res/values-xx/strings.xml"
check "setupwizard: other strings untouched" grep -q '>Welcome back<' "$W/res/values/strings.xml"

echo
if [ "$FAILS" -gt 0 ]; then
    echo "$FAILS check(s) failed"
    exit 1
fi
echo "all checks passed"
