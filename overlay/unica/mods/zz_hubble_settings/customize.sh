# shellcheck shell=bash disable=SC2034
# Copyright (c) 2026 HubbleROM contributors
# SPDX-License-Identifier: GPL-3.0-or-later

# HubbleROM branding for Settings. Runs after unica/mods/settings, which adds
# UN1CA Settings (by Salvo Giangreco, @salvogiangri) to SecSettings; this module
# only changes its look and names, and the About phone / Software information
# screens.
#
#   1. Hubble Settings: logo, banner, icon, color and the "UN1CA" names in the
#      Settings strings. The small UN1CA mark under the logo stays as credit.
#   2. About phone shows the source device (HUBBLE_ABOUT_DEVICE=source, the
#      default): model name from floating_feature BRAND_NAME and model number
#      from ro.hubble.about.model. HUBBLE_ABOUT_DEVICE=real keeps the base
#      behavior (Galaxy S20+, the real SM-G98xx number).
#   3. Artwork at the top of Software information (Android / One UI version).
#
# The artwork files are in SecSettings.apk/res/drawable-nodpi/ next to this
# script; docs/BRANDING.md lists their sizes.

source "$SRC_DIR/hubble/lib.sh" || return 1
HUBBLE_LOAD_PROFILE || ABORT "HubbleROM: cannot load the source profile"

SECSETTINGS_APK="$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk"
DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"
[ -d "$SECSETTINGS_APK/res" ] || ABORT "HubbleROM: decoded SecSettings not found"
grep -q -F 'unica_settings_title' "$SECSETTINGS_APK/res/values/strings.xml" || \
    ABORT "HubbleROM: UN1CA Settings missing from SecSettings (unica/mods/settings did not run)"

# 1. Hubble Settings
LOG_STEP_IN "- Rebranding UN1CA Settings as Hubble Settings"

while IFS= read -r f; do
    LOG "- Adding \"$f\" to /system/system/priv-app/SecSettings.apk"
    mkdir -p "$(dirname "$SECSETTINGS_APK/$f")"
    cp -a "$MODPATH/SecSettings.apk/$f" "$SECSETTINGS_APK/$f" || ABORT "HubbleROM: cannot copy $f"
done < <(cd "$MODPATH/SecSettings.apk" && find . -type f -printf '%P\n' | sort)

# Names: only the three strings that carry the ROM name. Other UN1CA strings
# (spoofing, extra settings...) describe features and stay as they are.
while IFS= read -r f; do
    sed -i -E \
        -e '/name="(unica_settings_title|keywords_unica_settings|unica_updates_title)"/ s/UN1CA/Hubble/g' \
        "$f"
done < <(find "$SECSETTINGS_APK/res" -type f -path '*/values*/strings.xml')

# Dashboard color of the Hubble Settings entry (UN1CA uses #95b9db; #1d63ed is the owner's icon color).
while IFS= read -r f; do
    sed -i -E 's|(<color name="sec_dashboard_unica_color">)[^<]*(</color>)|\1#ff1d63ed\2|' "$f"
done < <(find "$SECSETTINGS_APK/res" -type f -path '*/values*/colors.xml')

LOG_STEP_OUT

# 2. About phone
HUBBLE_ABOUT_DEVICE="${HUBBLE_ABOUT_DEVICE:-source}"
case "$HUBBLE_ABOUT_DEVICE" in
    source)
        HUBBLE_ABOUT_NAME="${HUBBLE_ABOUT_NAME:-$HUBBLE_SOURCE_NAME}"
        HUBBLE_ABOUT_MODEL="${HUBBLE_ABOUT_MODEL:-$HUBBLE_SOURCE_MODEL}"
        [ -n "$HUBBLE_ABOUT_NAME" ] && [ -n "$HUBBLE_ABOUT_MODEL" ] || \
            ABORT "HubbleROM: About phone name/model empty (source profile or HUBBLE_ABOUT_NAME/MODEL)"
        LOG_STEP_IN "- About phone: $HUBBLE_ABOUT_NAME ($HUBBLE_ABOUT_MODEL)"

        # Model name (also the default device name, Bluetooth and Wi-Fi Direct
        # name). Only the text changes; no feature is gated on it.
        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_SETTINGS_CONFIG_BRAND_NAME" "$HUBBLE_ABOUT_NAME"

        # Model number. unica/mods/settings makes ModelNameGetter read
        # ro.boot.em.model (the real device); point it at a display-only prop
        # instead, so ro.product.model and ro.boot.em.model (read by the
        # camera, the installer and the props hooks) are left alone.
        MODEL_NAME_GETTER="$(find "$SECSETTINGS_APK" -type f \
            -path '*/com/samsung/android/settings/deviceinfo/aboutphone/ModelNameGetter.smali' \
            -printf '%P\n' -quit)"
        [ "$MODEL_NAME_GETTER" ] || ABORT "HubbleROM: ModelNameGetter.smali not found"
        if grep -q -F '"ro.hubble.about.model"' "$SECSETTINGS_APK/$MODEL_NAME_GETTER"; then
            LOG "- ModelNameGetter already reads ro.hubble.about.model"
        elif grep -q -F '"ro.boot.em.model"' "$SECSETTINGS_APK/$MODEL_NAME_GETTER"; then
            SMALI_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" \
                "$MODEL_NAME_GETTER" "replace" \
                'getModelName()Ljava/lang/String;' \
                'ro.boot.em.model' \
                'ro.hubble.about.model'
        else
            ABORT "HubbleROM: ModelNameGetter does not read ro.boot.em.model (base changed?)"
        fi
        SET_PROP "system" "ro.hubble.about.model" "$HUBBLE_ABOUT_MODEL"

        LOG_STEP_OUT
        ;;
    real) LOG "- About phone: real device (HUBBLE_ABOUT_DEVICE=real)" ;;
    *) ABORT "HubbleROM: unknown HUBBLE_ABOUT_DEVICE \"$HUBBLE_ABOUT_DEVICE\" (source|real)" ;;
esac

# 3. Software information artwork
# The screen is found by the controller that shows the One UI version, not by
# a file name, because Samsung renames these XML files between releases.
SOFTWARE_INFO_XML="$(grep -l -r -F 'OneUIVersionPreferenceController' "$SECSETTINGS_APK/res/xml" 2> /dev/null | head -n 1)"
if [ -z "$SOFTWARE_INFO_XML" ]; then
    LOGW "HubbleROM: Software information XML not found, skipping its artwork"
elif grep -q -F 'hubble_software_info_art' "$SOFTWARE_INFO_XML"; then
    LOG "- Software information artwork already present"
else
    LOG "- Adding artwork to ${SOFTWARE_INFO_XML//$APKTOOL_DIR/}"
    # Insert the preference right after the (possibly multi-line) opening
    # <PreferenceScreen ...> tag.
    awk '
        !done && /<PreferenceScreen/ { open = 1 }
        { print }
        !done && open && />[[:space:]]*$/ {
            print "    <com.android.settingslib.widget.LayoutPreference android:layout=\"@layout/hubble_software_info_art\" android:selectable=\"false\" android:key=\"hubble_software_info_art\" />"
            done = 1; open = 0
        }
    ' "$SOFTWARE_INFO_XML" > "$SOFTWARE_INFO_XML.tmp" || ABORT "HubbleROM: awk failed"
    grep -q -F 'hubble_software_info_art' "$SOFTWARE_INFO_XML.tmp" || \
        ABORT "HubbleROM: could not insert the Software information artwork"
    mv "$SOFTWARE_INFO_XML.tmp" "$SOFTWARE_INFO_XML"
fi

unset SECSETTINGS_APK MODEL_NAME_GETTER SOFTWARE_INFO_XML f
