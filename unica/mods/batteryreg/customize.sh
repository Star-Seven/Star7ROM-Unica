# Show the regulatory rows (Battery health / cycle count / manufacture date /
# first use date) on Settings -> About phone -> Battery information. The Note10
# has no authenticating battery IC, so the stock 0x6a gate never exposes them;
# force the regulatory controller to report AVAILABLE.
SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_SETTINGS_ENABLE_EU_BATTERY_REGULATORY" "TRUE"

SMALI_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" \
    "smali_classes3/com/samsung/android/settings/deviceinfo/batteryinfo/BatteryRegulatoryPreferenceController.smali" \
    "return" \
    'getAvailabilityStatus()I' \
    '0'

# Battery life is gated on Rune.isJapanModel() (unsupported on every other CSC).
# Drop that region check so the value-based gate decides instead: it still needs
# a positive /sys/class/power_supply/battery/fg_asoc reading, so the row only
# appears where the fuel gauge exposes it.
#
# One UI 9.5 recompiled the method: it now consts v1=0x3 up front, returns it
# for non-Japan models (if-nez v0, :cond_0), then also hides the row while
# battery health info is available. Jumping straight to the :cond_2 value gate
# skips both early "unsupported" returns, matching the API 36 sdk hop.
if [ "${BUILD_ONEUI_95:-false}" = "true" ]; then
    SMALI_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" \
        "smali_classes3/com/samsung/android/settings/deviceinfo/batteryinfo/BatteryLifePreferenceController.smali" \
        "replace" \
        'getAvailabilityStatus()I' \
        'if-nez v0, :cond_0' \
        'goto :cond_2'
else
    SMALI_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" \
        "smali_classes3/com/samsung/android/settings/deviceinfo/batteryinfo/BatteryLifePreferenceController.smali" \
        "replace" \
        'getAvailabilityStatus()I' \
        'const/4 p0, 0x3' \
        'goto :cond_0'
fi
