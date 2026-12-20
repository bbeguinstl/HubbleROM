# shellcheck shell=bash disable=SC2034
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later

# "Welcome!" on the first setup wizard screen -> "Welcome to HubbleROM", in
# every language. Runs after the base's unica/mods/setupwizard.
#
# The string is found by its English text, not by name, because Samsung
# renames resources between releases: every <string> in res/values/strings.xml
# whose text is "Welcome" or "Welcome!" (or already "Welcome to HubbleROM", on an
# incremental build) is changed. HUBBLE_SUW_WELCOME_KEYS
# (space-separated resource names) overrides the search. Translations are in
# hubble/setupwizard/welcome.tsv; a language missing there gets the English text
# and a warning in the build log.

SETUPWIZARD_APK="$APKTOOL_DIR/system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk"
WELCOME_TSV="$SRC_DIR/hubble/setupwizard/welcome.tsv"
[ -f "$WELCOME_TSV" ] || ABORT "HubbleROM: $WELCOME_TSV not found"
if [ ! -f "$WORK_DIR/system/system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk" ] && \
        [ ! -d "$SETUPWIZARD_APK" ]; then
    LOGW "HubbleROM: SecSetupWizard_Global not in this firmware, skipping the welcome text"
    return 0
fi
DECODE_APK "system" "system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk"

WELCOME_KEYS="${HUBBLE_SUW_WELCOME_KEYS:-}"
if [ -z "$WELCOME_KEYS" ]; then
    WELCOME_KEYS="$(sed -n -E \
        's%^[[:space:]]*<string name="([^"]+)"[^>]*>[[:space:]]*([Ww]elcome!?|Welcome to HubbleROM)[[:space:]]*</string>.*%\1%p' \
        "$SETUPWIZARD_APK/res/values/strings.xml" | sort -u | tr '\n' ' ')"
fi
WELCOME_KEYS="${WELCOME_KEYS% }"

if [ -z "$WELCOME_KEYS" ]; then
    LOGW "HubbleROM: no \"Welcome\" string in SecSetupWizard_Global; set HUBBLE_SUW_WELCOME_KEYS. Candidates:"
    grep -i -E '<string name="[^"]*"[^>]*>[^<]*welcome' "$SETUPWIZARD_APK/res/values/strings.xml" | head -n 20 | \
        while IFS= read -r l; do LOGW "    $l"; done
else
    LOG_STEP_IN "- Setup wizard welcome text: $WELCOME_KEYS"
    while IFS= read -r f; do
        QUALIFIER="$(basename "$(dirname "$f")")"
        # values-pt-rBR-v34 -> pt-rBR; values-b+sr+Latn -> b+sr+Latn; values -> en
        LOCALE="$(awk -v q="$QUALIFIER" 'BEGIN {
            n = split(q, p, "-"); lang = ""; reg = ""
            for (i = 2; i <= n; i++) {
                if (lang == "" && (p[i] ~ /^[a-z][a-z][a-z]?$/ || p[i] ~ /^b\+/)) lang = p[i]
                else if (lang != "" && reg == "" && p[i] ~ /^r[A-Z][A-Z]$/) reg = p[i]
            }
            if (lang == "") lang = "en"
            print (reg == "" ? lang : lang "-" reg)
        }')"
        TEXT="$(awk -F '\t' -v l="$LOCALE" '
            /^#/ || NF != 2 { next }
            { t[$1] = $2 }
            END {
                lang = l; sub(/-.*/, "", lang)
                if (l in t) print t[l]; else if (lang in t) print t[lang]; else print ""
            }' "$WELCOME_TSV")"
        if [ -z "$TEXT" ]; then
            LOGW "HubbleROM: no welcome translation for \"$LOCALE\" ($QUALIFIER), using English"
            TEXT="$(awk -F '\t' '$1 == "en" { print $2 }' "$WELCOME_TSV")"
        fi
        # XML and Android string escaping.
        TEXT="$(sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' \
            -e "s/'/\\\\'/g" -e 's/"/\\"/g' <<< "$TEXT")"
        HUBBLE_KEYS="$WELCOME_KEYS" HUBBLE_TEXT="$TEXT" awk '
            BEGIN { n = split(ENVIRON["HUBBLE_KEYS"], k, " "); for (i = 1; i <= n; i++) keys[k[i]] = 1 }
            match($0, /<string name="[^"]+"[^>]*>.*<\/string>/) {
                name = $0; sub(/.*<string name="/, "", name); sub(/".*/, "", name)
                if (name in keys) {
                    open = $0; sub(/>.*/, ">", open)
                    print open ENVIRON["HUBBLE_TEXT"] "</string>"
                    next
                }
            }
            { print }
        ' "$f" > "$f.tmp" || ABORT "HubbleROM: awk failed on $f"
        mv "$f.tmp" "$f"
    done < <(grep -l -E "<string name=\"($(tr ' ' '|' <<< "$WELCOME_KEYS"))\"" \
        "$SETUPWIZARD_APK"/res/values*/strings.xml)
    LOG_STEP_OUT
fi

unset SETUPWIZARD_APK WELCOME_TSV WELCOME_KEYS QUALIFIER LOCALE TEXT f l
