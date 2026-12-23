# [
GET_FP_SENSOR_TYPE()
{
    if [[ "$1" == *"ultrasonic"* ]]; then
        echo "ultrasonic"
    elif [[ "$1" == *"optical"* ]]; then
        echo "optical"
    elif [[ "$1" == *"side"* ]]; then
        echo "side"
    else
        LOGE "Unsupported type: \"$1\""
    fi
}

RESOLVE_APKTOOL_PATH()
{
    local FILE="$1"
    local DIRECT_PATH="$APKTOOL_DIR/$FILE"
    if [ -f "$DIRECT_PATH" ]; then
        echo "$DIRECT_PATH"
        return 0
    fi

    local ROOT_REL="${FILE%%/smali*}"
    if [[ "$ROOT_REL" == "$FILE" ]]; then
        ROOT_REL="$(dirname "$FILE")"
    fi

    local ROOT_PATH="$APKTOOL_DIR/$ROOT_REL"
    local FILE_NAME
    FILE_NAME="$(basename "$FILE")"
    if [ -d "$ROOT_PATH" ]; then
        find "$ROOT_PATH" -type f -name "$FILE_NAME" | head -n 1
    fi
}

# VERSIONED_PATCH <relative patch dir> <name>
# Picks the patch that matches the source generation.
#
# One UI 9.5 renumbered the smali labels, moved the Log helper to
# DLog$$ExternalSyntheticOutline0, shifted classes between dex segments, and
# renumbered resource ids, so the 9.0 patches stop applying at exact context.
# APPLY_PATCH defaults to PATCH_DRIFT_POLICY=skip, which would leave these
# features at stock without failing the build. A rebased copy lives under a
# oneui95/ subdirectory for each patch that drifted; the rest are shared.
VERSIONED_PATCH()
{
    local DIR="$SRC_DIR/unica/patches/product_feature/$1"
    local REBASED="$DIR/oneui95/$2"
    if [[ "${SOURCE_API_LEVEL:-0}" -ge 37 ]] && [ -f "$REBASED" ]; then
        echo "$REBASED"
    else
        echo "$DIR/$2"
    fi
}

# SMALI_ALREADY_HAS <jar-relative smali path> <marker>...
# True when every marker is present in that decoded smali file.
#
# One UI 9.5 ships some of these product_feature patches already, so their hunks
# no longer apply - not because the donor changed the code, but because the
# donor's code is the patch. APPLY_PATCH cannot tell those apart and records both
# as skipped, which reads like lost work. Probe the patch's own result here and
# skip the patch deliberately, with the marker written down.
SMALI_ALREADY_HAS()
{
    local REL="$1"
    shift
    local FILE
    FILE="$(RESOLVE_APKTOOL_PATH "$REL")"
    [ -f "$FILE" ] || return 1

    # Match whole lines, not substrings: a substring test reports 0x10 as 0x1.
    # Indentation is trimmed from both sides because smali indents instructions
    # while a marker reads better unindented.
    local TRIMMED
    TRIMMED="$(sed 's/^[[:space:]]*//; s/[[:space:]]*$//' "$FILE")"

    local MARKER
    for MARKER in "$@"; do
        MARKER="$(printf '%s' "$MARKER" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
        printf '%s\n' "$TRIMMED" | grep -qxF -- "$MARKER" || return 1
    done
    return 0
}

# SMALI_ABSENT <jar-relative smali path> <word>
# True when the donor's copy of that smali file no longer mentions <word>.
#
# The inverse of SMALI_ALREADY_HAS: a donor that deleted the thing a patch edits
# (One UI 9.5 dropped LsRune.SECURITY_FINGERPRINT_IN_DISPLAY_OPTICAL), so the
# patch cannot apply and its drift skip would read as lost work. Skip it
# deliberately instead. Like the positive probe, it follows the class across dex
# segments, and it stays a substring test on purpose: a field declaration may or
# may not carry a "= value" suffix we do not want to guess.
SMALI_ABSENT()
{
    local FILE
    FILE="$(RESOLVE_APKTOOL_PATH "$1")"
    [ -f "$FILE" ] || return 0

    grep -qF -- "$2" "$FILE" && return 1
    return 0
}


SED_APKTOOL_FILE()
{
    local FILE="$1"
    shift

    local FILE_PATH
    FILE_PATH="$(RESOLVE_APKTOOL_PATH "$FILE")"
    if [ ! "$FILE_PATH" ]; then
        LOGW "\033[0;33m! APKTOOL file not found: /$FILE\033[0m"
        return 0
    fi

    sed -i "$@" "$FILE_PATH"
}
# ]

MODEL=$(echo -n "$TARGET_FIRMWARE" | cut -d "/" -f 1)
REGION=$(echo -n "$TARGET_FIRMWARE" | cut -d "/" -f 2)

if [[ "$SOURCE_PRODUCT_FIRST_API_LEVEL" != "$TARGET_PRODUCT_FIRST_API_LEVEL" ]]; then
    LOG_STEP_IN "- Applying MAINLINE_API_LEVEL patches"

    DECODE_APK "system" "system/framework/services.jar"

    FTP="
    system/framework/services.jar/smali/com/android/server/SystemServer.smali
    system/framework/services.jar/smali/com/android/server/enterprise/hdm/HdmVendorController.smali
    system/framework/services.jar/smali/com/android/server/enterprise/hdm/HdmSakManager.smali
    system/framework/services.jar/smali/com/android/server/knox/dar/ddar/ta/TAProxy.smali
    system/framework/services.jar/smali_classes2/com/android/server/power/PowerManagerUtil.smali
    system/framework/services.jar/smali_classes2/com/android/server/sepunion/EngmodeService\$EngmodeTimeThread.smali
    "
    for f in $FTP; do
        SED_APKTOOL_FILE "$f" "s/\"MAINLINE_API_LEVEL: $SOURCE_PRODUCT_FIRST_API_LEVEL\"/\"MAINLINE_API_LEVEL: $TARGET_PRODUCT_FIRST_API_LEVEL\"/g"
        SED_APKTOOL_FILE "$f" "s/\"$SOURCE_PRODUCT_FIRST_API_LEVEL\"/\"$TARGET_PRODUCT_FIRST_API_LEVEL\"/g"
    done
    LOG_STEP_OUT
fi

if [[ "$SOURCE_AUTO_BRIGHTNESS_TYPE" != "$TARGET_AUTO_BRIGHTNESS_TYPE" && "$TARGET_AUTO_BRIGHTNESS_TYPE" != "4" ]]; then
    LOG_STEP_IN "- Applying auto brightness type patches"

    DECODE_APK "system" "system/framework/services.jar"
    DECODE_APK "system" "system/framework/ssrm.jar"
    DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"

    FTP="
    system/framework/services.jar/smali_classes2/com/android/server/power/PowerManagerUtil.smali
    system/framework/ssrm.jar/smali/com/android/server/ssrm/PreMonitor.smali
    system/priv-app/SecSettings/SecSettings.apk/smali_classes4/com/samsung/android/settings/Rune.smali
    "
    for f in $FTP; do
        SED_APKTOOL_FILE "$f" "s/\"$SOURCE_AUTO_BRIGHTNESS_TYPE\"/\"$TARGET_AUTO_BRIGHTNESS_TYPE\"/g"
    done

    # WORKAROUND: Skip failure on CALIBRATEDLUX
    if [[ "$TARGET_AUTO_BRIGHTNESS_TYPE" == "3" ]]; then
        HEX_PATCH "$WORK_DIR/system/system/lib64/libsensorservice.so" "284B009420008052" "284B009400008052"
    fi
    LOG_STEP_OUT
fi

if [[ "$SOURCE_FP_SENSOR_CONFIG" != "$TARGET_FP_SENSOR_CONFIG" ]]; then
    LOG_STEP_IN "- Applying fingerprint sensor patches"

    DECODE_APK "system" "system/framework/framework.jar"
    DECODE_APK "system" "system/framework/services.jar"
    DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"
    DECODE_APK "system" "system/priv-app/BiometricSetting/BiometricSetting.apk"
    DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk"

    FTP="
    system/framework/framework.jar/smali_classes2/android/hardware/fingerprint/FingerprintManager.smali
    system/framework/framework.jar/smali_classes2/android/hardware/fingerprint/HidlFingerprintSensorConfig.smali
    system/framework/framework.jar/smali_classes5/com/samsung/android/bio/fingerprint/SemFingerprintManager.smali
    system/framework/framework.jar/smali_classes5/com/samsung/android/bio/fingerprint/SemFingerprintManager\$Characteristics.smali
    system/framework/framework.jar/smali_classes6/com/samsung/android/rune/InputRune.smali
    system/priv-app/SecSettings/SecSettings.apk/smali_classes4/com/samsung/android/settings/biometrics/fingerprint/FingerprintEntry.smali
    system/priv-app/SecSettings/SecSettings.apk/smali_classes4/com/samsung/android/settings/biometrics/fingerprint/FingerprintLockSettings.smali
    "
    for f in $FTP; do
        SED_APKTOOL_FILE "$f" "s/$SOURCE_FP_SENSOR_CONFIG/$TARGET_FP_SENSOR_CONFIG/g"
    done

    if [[ "$(GET_FP_SENSOR_TYPE "$TARGET_FP_SENSOR_CONFIG")" == "ultrasonic" ]]; then
        # Android 16 graphics libraries form one tightly coupled platform ABI.
        # The legacy e1s prebuilts are Android 15 and make API 36 vendor HALs
        # pull a graphics.common provider that the source system cannot expose.
        # Keep the coherent source-native stack; the feature-specific behavior
        # is enabled by the framework/SystemUI patches and floating features
        # below.
        if [[ "$SOURCE_API_LEVEL" -lt 36 ]]; then
            ADD_TO_WORK_DIR "e1sxxx" "system" "system/bin/surfaceflinger"
            ADD_TO_WORK_DIR "e1sxxx" "system" "system/lib64/libgui.so"
            ADD_TO_WORK_DIR "e1sxxx" "system" "system/lib64/libui.so"
        else
            LOG "- Keeping API $SOURCE_API_LEVEL source graphics core for ultrasonic fingerprint"
        fi
        APPLY_PATCH "system" "system/framework/services.jar" "$SRC_DIR/unica/patches/product_feature/fingerprint/services.jar/0001-Set-FP_FEATURE_SENSOR_IS_OPTICAL-to-false.patch"
        APPLY_PATCH "system" "system/priv-app/BiometricSetting/BiometricSetting.apk" "$SRC_DIR/unica/patches/product_feature/fingerprint/BiometricSetting.apk/0001-Set-FP_FEATURE_SENSOR_IS_OPTICAL-to-false.patch"
        # One UI 9.5 removed LsRune.SECURITY_FINGERPRINT_IN_DISPLAY_OPTICAL
        # entirely (nothing in SystemUI reads it any more; the sensor type is
        # decided by the floating feature below). Probe for the old field and
        # skip deliberately instead of recording a drift skip.
        if SMALI_ABSENT "system_ext/priv-app/SystemUI/SystemUI.apk/smali/com/android/systemui/LsRune.smali" "SECURITY_FINGERPRINT_IN_DISPLAY_OPTICAL"; then
            LOG "- SystemUI LsRune no longer declares SECURITY_FINGERPRINT_IN_DISPLAY_OPTICAL, skipping 0001"
        else
            APPLY_PATCH "system_ext" "priv-app/SystemUI/SystemUI.apk" "$SRC_DIR/unica/patches/product_feature/fingerprint/SystemUI.apk/0001-Set-SECURITY_FINGERPRINT_IN_DISPLAY_OPTICAL-to-false.patch"
        fi
        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_BIOAUTH_CONFIG_FINGERPRINT_FEATURES" "ultrasonic_display_phone"
        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_LCD_CONFIG_LOCAL_HBM" "0"
    elif [[ "$(GET_FP_SENSOR_TYPE "$TARGET_FP_SENSOR_CONFIG")" == "optical" ]]; then
        APPLY_PATCH "system" "system/priv-app/BiometricSetting/BiometricSetting.apk" "$SRC_DIR/unica/patches/product_feature/fingerprint/BiometricSetting.apk/0002-Always-use-ultrasonic-FOD-animation.patch"
    elif [[ "$(GET_FP_SENSOR_TYPE "$TARGET_FP_SENSOR_CONFIG")" == "side" ]]; then
        ADD_TO_WORK_DIR "b6qxxx" "system" "."
        DELETE_FROM_WORK_DIR "system" "system/priv-app/BiometricSetting/oat"
        APPLY_PATCH "system" "system/framework/services.jar" "$SRC_DIR/unica/patches/product_feature/fingerprint/services.jar/0001-Set-FP_FEATURE_SENSOR_IS_OPTICAL-to-false.patch"
        if SMALI_ABSENT "system_ext/priv-app/SystemUI/SystemUI.apk/smali/com/android/systemui/LsRune.smali" "SECURITY_FINGERPRINT_IN_DISPLAY_OPTICAL"; then
            LOG "- SystemUI LsRune no longer declares SECURITY_FINGERPRINT_IN_DISPLAY_OPTICAL, skipping 0001"
        else
            APPLY_PATCH "system_ext" "priv-app/SystemUI/SystemUI.apk" "$SRC_DIR/unica/patches/product_feature/fingerprint/SystemUI.apk/0001-Set-SECURITY_FINGERPRINT_IN_DISPLAY_OPTICAL-to-false.patch"
        fi
        APPLY_PATCH "system_ext" "priv-app/SystemUI/SystemUI.apk" "$SRC_DIR/unica/patches/product_feature/fingerprint/SystemUI.apk/0002-Set-SECURITY_FINGERPRINT_IN_DISPLAY-to-false.patch"
        APPLY_PATCH "system" "system/framework/services.jar" "$SRC_DIR/unica/patches/product_feature/fingerprint/services.jar/0002-Set-FP_FEATURE_SENSOR_IS_IN_DISPLAY_TYPE-to-false.patch"
    fi
    LOG_STEP_OUT
fi

if ! $SOURCE_HAS_QHD_DISPLAY || [ "${BUILD_ONEUI_95:-false}" = "true" ]; then
    if $TARGET_HAS_QHD_DISPLAY; then
        LOG_STEP_IN "- Applying multi resolution patches"

        DECODE_APK "system" "system/framework/framework.jar"
        DECODE_APK "system" "system/framework/gamemanager.jar"
        DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"

        # Do not splice Android 15 e2s platform binaries into Android 16.
        # The API 36 source surfaceflinger already contains Samsung's
        # MultiResolution implementation. Keeping all five source files as a
        # unit also preserves the exact graphics.common AIDL generation used
        # by the rest of the framework and by the legacy d2s vendor closure.
        if [[ "$SOURCE_API_LEVEL" -lt 36 ]]; then
            ADD_TO_WORK_DIR "e2sxxx" "system" "system/bin/bootanimation"
            ADD_TO_WORK_DIR "e2sxxx" "system" "system/bin/surfaceflinger"
            ADD_TO_WORK_DIR "e2sxxx" "system" "system/lib64/libgui.so"
            ADD_TO_WORK_DIR "e2sxxx" "system" "system/lib64/libui.so"
            ADD_TO_WORK_DIR "e2sxxx" "system" "system/lib64/libandroid_runtime.so"
        else
            LOG "- Keeping API $SOURCE_API_LEVEL source graphics core for multi resolution"
        fi
        if ! $SOURCE_HAS_QHD_DISPLAY; then
            ADD_TO_WORK_DIR "e2sxxx" "system" "media"
        fi
        # Keep CoreRune.FW_DYNAMIC_RESOLUTION_CONTROL at its stock value so the
        # panel comes up native. WindowManagerService.applyForcedPropertiesForDefaultDisplay
        # force-fits the display to 75% (1440x3040 -> 1080x2280@420) whenever that
        # gate is true: it reads /sys/class/lcd/panel/window_type, the read throws
        # on exynos9825, and the fallthrough scales the display and persists
        # display_size_forced every boot. The resolution/framework.jar/0001 patch
        # is what flips the gate on, so it is only applied when
        # STAR7_AUTO_FORCE_DEFAULT_RESOLUTION=true (matching the a17 default
        # branch). The Settings resolution menu is unaffected because
        # setForcedDisplaySizeDensity is not gated by this flag.
        if ${STAR7_AUTO_FORCE_DEFAULT_RESOLUTION:-false}; then
            APPLY_PATCH "system" "system/framework/framework.jar" "$SRC_DIR/unica/patches/product_feature/resolution/framework.jar/0001-Enable-dynamic-resolution-control.patch"
        else
            LOG "- Keeping CoreRune.FW_DYNAMIC_RESOLUTION_CONTROL at stock (native default resolution)"
        fi
        if [ "${BUILD_ONEUI_95:-false}" = "true" ]; then
            # Settings changes resolution through setForcedDisplaySizeDensity, not a
            # user-preferred display mode. With the stock policy gate on,
            # WindowManagerService clears display_size_forced at every boot while
            # keeping display_density_forced: native QHD+ with the smaller FHD+ density
            # (tiny fonts) until the user toggles the resolution again.
            APPLY_PATCH "system" "system/framework/framework.jar" "$SRC_DIR/unica/patches/product_feature/resolution/framework.jar/oneui95/0001-Disable-multi-resolution-policy.patch"
        fi
        if [ "${BUILD_ONEUI_95:-false}" != "true" ]; then
            APPLY_PATCH "system" "system/framework/gamemanager.jar" "$SRC_DIR/unica/patches/product_feature/resolution/gamemanager.jar/0001-Enable-dynamic-resolution-control.patch"
            APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$SRC_DIR/unica/patches/product_feature/resolution/SecSettings.apk/0001-Enable-dynamic-resolution-control.patch"
        else
            LOG "- oneUI9.5: a17-only resolution 0001 patches are N/A (the 9.5 stock already covers them):"
            LOG "    gamemanager.jar/0001: 9.5 GameDisplayListener has no String.equals target, and already has MULTI_RESOLUTION_SUPPORTED plus resolution-change detection"
            LOG "    SecSettings.apk/0001: 9.5 ScreenResolutionPreferenceController already returns 0 (SHOW) outside desktop windowing; setDisplayMode rewritten by oneui95/0005"
        fi
        # The availability controllers are what actually enable the resolution
        # submenu and retire the S24 FE high-refresh entry; 0001 alone only
        # lifts the entry row. Kept as a second patch so it can be dropped
        # independently if the donor source changes.
        APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH resolution/SecSettings.apk 0002-Fix-resolution-submenu-and-disable-HFR.patch)"
        APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH resolution/SecSettings.apk 0003-Hide-high-refresh-rate-entries.patch)"
        APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH resolution/SecSettings.apk 0004-Enable-resolution-options.patch)"
        APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH resolution/SecSettings.apk 0005-Rewrite-setDisplayMode-for-forced-size.patch)"
        # The 9.5 donor still blocks WQHD+ resolution changes behind the
        # high-refresh-rate state check (ScreenResolutionDialog + an AlertDialog
        # in ScreenResolutionFragment$2). The Note10+ panel is 60Hz-only, so
        # always apply the selected resolution instead of showing the
        # "not supported in QHD+ resolution or while Power saving is on" prompt.
        if [ "${BUILD_ONEUI_95:-false}" = "true" ]; then
            APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH resolution/SecSettings.apk 0006-Always-apply-resolution-in-single-choice-controller.patch)"
            APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH resolution/SecSettings.apk 0007-Drop-WQHD-HFR-conflict-dialog-in-resolution-fragment.patch)"
            APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH resolution/SecSettings.apk 0008-Fix-resolution-submenu-dimensions.patch)"
        fi
        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_COMMON_CONFIG_DYN_RESOLUTION_CONTROL" "WQHD,FHD,HD"
        LOG_STEP_OUT
    fi
fi

# Adaptive Color Tone (EAD) stays off (STAR7_ENABLE_EAD=false): its
# WhiteRGBChanger writes the same mdnie whiteRGB registers Eye Comfort uses, so
# enabling it breaks Eye Comfort. Hide the now-ineffective Settings toggle.
if [ "${STAR7_ENABLE_EAD:-false}" != "true" ]; then
    LOG_STEP_IN "- Hiding the Adaptive Color Tone (EAD) entry"
    DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"
    APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH mdnie/hw/SecSettings.apk 0002-Hide-EAD-entry.patch)"
    LOG_STEP_OUT
fi

if ! $SOURCE_HAS_HW_MDNIE; then
    if $TARGET_HAS_HW_MDNIE; then
        LOG_STEP_IN "- Applying HW mDNIe patches"

        DECODE_APK "system" "system/framework/framework.jar"
        DECODE_APK "system" "system/framework/services.jar"
        DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"
        DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk"

        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_LCD_SUPPORT_MDNIE_HW" "TRUE"
        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_COMMON_SUPPORT_COLOR_LENS" "TRUE"
        if SMALI_ALREADY_HAS "system/framework/framework.jar/smali_classes4/android/view/accessibility/A11yRune.smali" \
            '.field public static final blacklist A11Y_COLOR_BOOL_SUPPORT_MDNIE_HW:Z = true' \
            'const/16 v2, 0x23'; then
            LOG "- HW mDNIe framework flags already enabled in the donor, skipping 0001"
        else
            APPLY_PATCH "system" "system/framework/framework.jar" "$(VERSIONED_PATCH mdnie/hw/framework.jar 0001-Enable-HW-mDNIe.patch)"
        fi
        if SMALI_ALREADY_HAS "system/framework/services.jar/smali_classes2/com/samsung/android/hardware/display/SemMdnieManagerService.smali" \
            '.field public mCurtainModeIsRunning:Z' \
            '.method public static sysfsWrite_CB(ILjava/lang/String;[I)Z'; then
            LOG "- HW mDNIe service already enabled in the donor, skipping services 0001"
        else
            APPLY_PATCH "system" "system/framework/services.jar" "$SRC_DIR/unica/patches/product_feature/mdnie/hw/services.jar/0001-Enable-HW-mDNIe.patch"
        fi
        # Keep the 2-arg client overload even with EAD disabled: the sead APK below
        # is persistent and started on boot, so without this it dies with
        # NoSuchMethodError setEadMode(I[I)V. The overload forwards to the stock
        # 3-arg method and is otherwise inert.
        APPLY_PATCH "system" "system/framework/framework.jar" "$(VERSIONED_PATCH mdnie/hw/framework.jar 0002-Add-EAD-call-site-shim.patch)"
        ADD_TO_WORK_DIR "e2sxxx" "system" "system/bin/mafpc_write" 0 2000 755 "u:object_r:mafpc_write_exec:s0"

        # Environment Adaptive Display (EAD / "环境自适应", com.samsung.android.sead) is
        # DISABLED by default. EAD and Eye Comfort Shield (护眼模式,
        # BlueLightFilterService) are separate features, but sead's WhiteRGBChanger
        # writes the same /sys/class/mdnie/mdnie{1}/whiteRGB registers that Eye
        # Comfort's colour temperature uses, so enabling EAD breaks Eye Comfort. The
        # reference ImpulseROM build ships the sead APK yet never enables EAD: its
        # SecEADPreferenceController stays disabled (0x3) and setEadMode(II[I)V is an
        # empty stub. Set STAR7_ENABLE_EAD=true only to develop EAD, and expect to
        # also fix the Eye Comfort whiteRGB conflict first.
        #
        # The sead APK is staged ONLY when EAD is enabled. The e2s prebuilt
        # hard-codes framework array IDs and dies on every service start
        # (getWhiteRGBOffsetArray -> split() on a null string); the resource-ID
        # patch below only rebases those IDs for an API 36 framework-res. This port
        # runs an API 37 (Android 17) framework-res, where the array table has moved
        # again, so the patched IDs resolve to null and sead crash-loops until
        # RescueParty warm-reboots the device. Leaving the APK out is the correct
        # state: EAD is off, so nothing needs it, and there is no crash to escalate.
        # ImpulseROM's oneui9 branch guards the same three steps with
        # `IMPULSE_DONOR_API -le 36`, so on its A17 build it also skips the APK.
        if [ "${STAR7_ENABLE_EAD:-false}" = "true" ]; then
            ADD_TO_WORK_DIR "e2sxxx" "system" "system/etc/permissions/privapp-permissions-com.samsung.android.sead.xml" 0 0 644 "u:object_r:system_file:s0"
            ADD_TO_WORK_DIR "e2sxxx" "system" "system/priv-app/EnvironmentAdaptiveDisplay"
            APPLY_PATCH "system" "system/priv-app/EnvironmentAdaptiveDisplay/EnvironmentAdaptiveDisplay.apk" "$SRC_DIR/unica/patches/product_feature/mdnie/hw/EnvironmentAdaptiveDisplay.apk/0001-Fix-framework-resource-IDs-for-API-36.patch"

            APPLY_PATCH "system" "system/framework/services.jar" "$SRC_DIR/unica/patches/product_feature/mdnie/hw/services.jar/0002-Enable-EAD.patch"
            APPLY_PATCH "system" "system/framework/services.jar" "$SRC_DIR/unica/patches/product_feature/mdnie/hw/services.jar/0003-Implement-EAD-sysfs-write.patch"
            APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$SRC_DIR/unica/patches/product_feature/mdnie/hw/SecSettings.apk/0001-Enable-EAD.patch"
            APPLY_PATCH "system_ext" "priv-app/SystemUI/SystemUI.apk" "$SRC_DIR/unica/patches/product_feature/mdnie/hw/SystemUI.apk/0001-Enable-EAD.patch"
        else
            LOG "- Environment Adaptive Display (sead) left disabled (Eye Comfort Shield unaffected)"
        fi
        LOG_STEP_OUT
    fi
fi

if ! $SOURCE_MDNIE_SUPPORT_HDR_EFFECT; then
    if $TARGET_MDNIE_SUPPORT_HDR_EFFECT; then
        LOG_STEP_IN "- Applying mDNIe HDR effect patches"

        DECODE_APK "system" "system/priv-app/SettingsProvider/SettingsProvider.apk"

        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_COMMON_SUPPORT_HDR_EFFECT" "TRUE"
        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_MMFW_SUPPORT_HW_HDR" "TRUE"
        if SMALI_ALREADY_HAS "system/priv-app/SecSettings/SecSettings.apk/smali_classes4/com/samsung/android/settings/usefulfeature/videoenhancer/SecBrightenUpVideoPreferenceController.smali" \
            'invoke-static {p0}, Lcom/samsung/android/settings/usefulfeature/UsefulfeatureUtils;->isVideoBrightnessMenuDisabled(Landroid/content/Context;)Z' \
            'const/4 p0, 0x5'; then
            LOG "- mDNIe HDR effect settings already enabled in the donor, skipping 0001"
        else
            APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$SRC_DIR/unica/patches/product_feature/mdnie/hdr/SecSettings.apk/0001-Enable-HDR-Settings.patch"
        fi
        if SMALI_ALREADY_HAS "system/priv-app/SettingsProvider/SettingsProvider.apk/smali/com/android/providers/settings/SecUpgradeController.smali" \
            'const-string v4, "hdr_effect"' \
            'const-string v1, "ead_enabled"'; then
            LOG "- mDNIe HDR effect settings provider already seeded in the donor, skipping 0001"
        else
            APPLY_PATCH "system" "system/priv-app/SettingsProvider/SettingsProvider.apk" "$SRC_DIR/unica/patches/product_feature/mdnie/hdr/SettingsProvider.apk/0001-Enable-HDR-Settings.patch"
        fi
        LOG_STEP_OUT
    fi
fi

if [[ "$SOURCE_MDNIE_SUPPORTED_MODES" != "$TARGET_MDNIE_SUPPORTED_MODES" ]]; then
    LOG_STEP_IN "- Applying mDNIe features patches"

    DECODE_APK "system" "system/framework/services.jar"

    SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_COMMON_CONFIG_MDNIE_MODE" "$TARGET_MDNIE_SUPPORTED_MODES"

    FTP="
    system/framework/services.jar/smali_classes2/com/samsung/android/hardware/display/SemMdnieManagerService.smali
    "
    for f in $FTP; do
        SED_APKTOOL_FILE "$f" "s/\"$SOURCE_MDNIE_SUPPORTED_MODES\"/\"$TARGET_MDNIE_SUPPORTED_MODES\"/g"
    done
    LOG_STEP_OUT
fi

DECODE_APK "system" "system/framework/framework.jar"

if [[ "$TARGET_HFR_SEAMLESS_BRT" == "none" && "$TARGET_HFR_SEAMLESS_LUX" == "none" ]]; then
    if SMALI_ALREADY_HAS "system/framework/framework.jar/smali_classes6/com/samsung/android/hardware/display/RefreshRateConfig.smali" \
        'const-string v2, "89,91"' 'const-string v1, "260,2500"'; then
        APPLY_PATCH "system" "system/framework/framework.jar" "$SRC_DIR/unica/patches/product_feature/hfr/framework.jar/0001-Remove-brightness-threshold-values.patch"
    else
        LOG "- RefreshRateConfig carries no brightness thresholds in the donor, skipping 0001"
    fi
else

    FTP="
    system/framework/framework.jar/smali_classes6/com/samsung/android/hardware/display/RefreshRateConfig.smali
    "
    for f in $FTP; do
        SED_APKTOOL_FILE "$f" "s/\"$SOURCE_HFR_SEAMLESS_BRT\"/\"$TARGET_HFR_SEAMLESS_BRT\"/g"
        SED_APKTOOL_FILE "$f" "s/\"$SOURCE_HFR_SEAMLESS_LUX\"/\"$TARGET_HFR_SEAMLESS_LUX\"/g"
    done
fi

if [[ "$SOURCE_HFR_MODE" != "$TARGET_HFR_MODE" ]]; then
    LOG_STEP_IN "- Applying HFR_MODE patches"

    DECODE_APK "system" "system/framework/framework.jar"
    DECODE_APK "system" "system/framework/gamemanager.jar"
    DECODE_APK "system" "system/framework/secinputdev-service.jar"
    DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"
    DECODE_APK "system" "system/priv-app/SettingsProvider/SettingsProvider.apk"
    DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk"

    FTP="
    system/framework/framework.jar/smali_classes6/com/samsung/android/hardware/display/RefreshRateConfig.smali
    system/framework/gamemanager.jar/smali/com/samsung/android/game/GameManagerService.smali
    system/framework/secinputdev-service.jar/smali/com/samsung/android/hardware/secinputdev/SemInputDeviceManagerService.smali
    system/framework/secinputdev-service.jar/smali/com/samsung/android/hardware/secinputdev/SemInputFeatures.smali
    system/framework/secinputdev-service.jar/smali/com/samsung/android/hardware/secinputdev/SemInputFeaturesExtra.smali
    system/priv-app/SecSettings/SecSettings.apk/smali_classes4/com/samsung/android/settings/display/SecDisplayUtils.smali
    system/priv-app/SettingsProvider/SettingsProvider.apk/smali/com/android/providers/settings/DatabaseHelper.smali
    system_ext/priv-app/SystemUI/SystemUI.apk/smali/com/android/systemui/LsRune.smali
    "
    for f in $FTP; do
        SED_APKTOOL_FILE "$f" "s/\"$SOURCE_HFR_MODE\"/\"$TARGET_HFR_MODE\"/g"
    done

    if [[ "$TARGET_HFR_MODE" -eq 0 ]]; then
        REPL=1
    else
        REPL=$TARGET_HFR_MODE
    fi
    SED_APKTOOL_FILE "system/framework/framework.jar/smali_classes6/com/samsung/android/rune/CoreRune.smali" "s/\"$SOURCE_HFR_MODE\"/\"$REPL\"/g"
    LOG_STEP_OUT
fi

if [[ "$SOURCE_HFR_SUPPORTED_REFRESH_RATE" != "$TARGET_HFR_SUPPORTED_REFRESH_RATE" ]]; then
    LOG_STEP_IN "- Applying HFR_SUPPORTED_REFRESH_RATE patches"

    DECODE_APK "system" "system/framework/framework.jar"
    DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"

    FTP="
    system/framework/framework.jar/smali_classes6/com/samsung/android/hardware/display/RefreshRateConfig.smali
    system/priv-app/SecSettings/SecSettings.apk/smali_classes4/com/samsung/android/settings/display/SecDisplayUtils.smali
    "
    for f in $FTP; do
        if [[ "$TARGET_HFR_SUPPORTED_REFRESH_RATE" != "none" ]]; then
            SED_APKTOOL_FILE "$f" "s/\"$SOURCE_HFR_SUPPORTED_REFRESH_RATE\"/\"$TARGET_HFR_SUPPORTED_REFRESH_RATE\"/g"
        else
            SED_APKTOOL_FILE "$f" "s/\"$SOURCE_HFR_SUPPORTED_REFRESH_RATE\"/\"\"/g"
        fi
    done
    LOG_STEP_OUT
fi
if [[ "$SOURCE_HFR_DEFAULT_REFRESH_RATE" != "$TARGET_HFR_DEFAULT_REFRESH_RATE" ]]; then
    LOG_STEP_IN "- Applying HFR_DEFAULT_REFRESH_RATE patches"

    DECODE_APK "system" "system/framework/framework.jar"
    DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"
    DECODE_APK "system" "system/priv-app/SettingsProvider/SettingsProvider.apk"

    FTP="
    system/framework/framework.jar/smali_classes6/com/samsung/android/hardware/display/RefreshRateConfig.smali
    system/priv-app/SecSettings/SecSettings.apk/smali_classes4/com/samsung/android/settings/display/SecDisplayUtils.smali
    system/priv-app/SettingsProvider/SettingsProvider.apk/smali/com/android/providers/settings/DatabaseHelper.smali
    "
    for f in $FTP; do
        SED_APKTOOL_FILE "$f" "s/\"$SOURCE_HFR_DEFAULT_REFRESH_RATE\"/\"$TARGET_HFR_DEFAULT_REFRESH_RATE\"/g"
    done
    LOG_STEP_OUT
fi

if [[ "$TARGET_DISPLAY_CUTOUT_TYPE" == "right" ]]; then
    if [[ "${TARGET_ONEROM_STATUSBAR_CUTOUT:-false}" == "true" ]]; then
        # The OneROM-style statusbar_cutout module owns the right punch hole
        # padding. The new-algorithm patch used Intrinsics.checkNotNull, which
        # the S948B SystemUI's R8-minified Kotlin stdlib does not ship, and
        # boot-looped SystemUI (NoSuchMethodError in calculateLeftPadding).
        LOG "- Right cutout handled by statusbar_cutout module (OneROM port)"
    else
        # 0001-Add-right-cutout-support.patch was removed with this fix; a
        # right-cutout target must enable the statusbar_cutout module instead.
        LOGW "TARGET_DISPLAY_CUTOUT_TYPE=right but TARGET_ONEROM_STATUSBAR_CUTOUT is not true: set it in target/<codename>/config.sh (the old cutout patch is gone)"
    fi
fi

if [[ "$SOURCE_DVFS_CONFIG_NAME" != "$TARGET_DVFS_CONFIG_NAME" ]]; then
    LOG_STEP_IN "- Applying DVFS patches"

    DECODE_APK "system" "system/framework/ssrm.jar"

    FTP="
    system/framework/ssrm.jar/smali/com/android/server/ssrm/Feature.smali
    "
    for f in $FTP; do
        SED_APKTOOL_FILE "$f" "s/\"$SOURCE_DVFS_CONFIG_NAME\"/\"$TARGET_DVFS_CONFIG_NAME\"/g"
    done
    LOG_STEP_OUT
fi

if $SOURCE_IS_ESIM_SUPPORTED; then
    if ! $TARGET_IS_ESIM_SUPPORTED; then
        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_COMMON_CONFIG_EMBEDDED_SIM_SLOTSWITCH" --delete
        SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_COMMON_SUPPORT_EMBEDDED_SIM" --delete
    fi
fi

if [ -f "$FW_DIR/${MODEL}_${REGION}/system/system/etc/permissions/com.sec.feature.cover.xml" ]; then
    LOG_STEP_IN "- Adding LED Case Cover support"
    ADD_TO_WORK_DIR "p3sxxx" "system" "system/priv-app/LedCoverService/LedCoverService.apk"
    ADD_TO_WORK_DIR "p3sxxx" "system" "system/etc/permissions/privapp-permissions-com.sec.android.cover.ledcover.xml"
    LOG_STEP_OUT
fi

if [ ! -f "$FW_DIR/${MODEL}_${REGION}/vendor/etc/permissions/android.hardware.strongbox_keystore.xml" ]; then
    LOG_STEP_IN "- Applying strongbox patches"
    APPLY_PATCH "system" "system/framework/framework.jar" "$SRC_DIR/unica/patches/product_feature/strongbox/framework.jar/0001-Disable-StrongBox-in-DevRootKeyATCmd.patch"
    LOG_STEP_OUT
fi

DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"
DECODE_APK "system" "system/framework/semwifi-service.jar"

if $SOURCE_SUPPORT_WIFI_7; then
    if ! $TARGET_SUPPORT_WIFI_7; then
        LOG_STEP_IN "- Applying Wi-Fi 7 patches"
        APPLY_PATCH "system" "system/framework/semwifi-service.jar" "$(VERSIONED_PATCH wifi/semwifi-service.jar 0001-Disable-Wi-Fi-7-support.patch)"
        APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH wifi/SecSettings.apk 0001-Disable-Wi-Fi-7-support.patch)"
        LOG_STEP_OUT
    fi
fi

if $SOURCE_SUPPORT_HOTSPOT_DUALAP; then
    if ! $TARGET_SUPPORT_HOTSPOT_DUALAP; then
        LOG_STEP_IN "- Applying Hotspot DualAP patches"
        APPLY_PATCH "system" "system/framework/semwifi-service.jar" "$(VERSIONED_PATCH wifi/semwifi-service.jar 0002-Disable-DualAP-support.patch)"
        APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH wifi/SecSettings.apk 0002-Disable-DualAP-support.patch)"
        LOG_STEP_OUT
    fi
fi

# A target that does not support DualAP has a single radio, so the framework
# cannot run a bridged (dual-band) AP. A start that carries 5GHz fails in the
# prebuilt vendor hostapd and the hotspot auto-closes:
#   startSoftAp: channels {3=0} -> CreateHostapdConfig: band= 3
#   -> Failed to create config params -> IHostapd.addAccessPoint failed: 2
#   -> wifiApState=14 -> stopSoftAp
# Band 3 is BAND_2GHZ|BAND_5GHZ, manufactured by AOSP SoftApManager itself:
# isBridgedApAvailable() is false here, so it takes its single-AP fallback
# ("Fallback to single AP mode with band 3") and ORs the configured bands.
# The only source of a multi-band request left is Samsung's dual-band table
# SemSoftApConfiguration$1 (mDualAp5GHzChannels = {1=0, 2=149}). Make it
# single-band 2.4GHz {1=0}, the same shape Samsung's own 2.4GHz collapse uses,
# so a multi-band config can never form and the band-3 fallback can never run.
# 2.4GHz is the band that is verified to work; the 2.4+5GHz selector option
# degrades to it, the 5GHz-only option ({2=149}) is a single-band config and is
# untouched, and the Settings band list keeps all three options visible. Gated
# on the target flag alone so it never depends on source-side DualAP detection.
if ! $TARGET_SUPPORT_HOTSPOT_DUALAP; then
    LOG_STEP_IN "- Defaulting the SoftAP to 2.4GHz (single-radio target)"
    APPLY_PATCH "system" "system/framework/semwifi-service.jar" "$(VERSIONED_PATCH wifi/semwifi-service.jar 0005-Default-the-SoftAP-to-2.4GHz.patch)"
    LOG_STEP_OUT

    # The wifi_ap_wifi_sharing setting is 0 here and cannot be set: the chip
    # reports supportWifiSharing() false, so isWifiSharingSupported() is false and
    # the Settings toggle refuses to write it. readWifiSharingMode() therefore
    # returns false, and handleWifiSharingSoftap(true) runs its "WiFi sharing is
    # OFF, disabling wifi" branch and calls setWifiEnabled(false) ~65 ms after the
    # AP comes up -- Wi-Fi drops, the tethering session is cancelled and the AP is
    # removed. Force the method to report sharing enabled so the STA (wlan0) stays
    # up beside the SoftAP (swlan0) and the hotspot shares Wi-Fi, which is what the
    # user expects ("正常也是可以在使用WiFi的情况下进行热点分享的"). This is the inverse
    # of the earlier, reverted 0006, which forced the same method false.
    APPLY_PATCH "system" "system/framework/semwifi-service.jar" "$(VERSIONED_PATCH wifi/semwifi-service.jar 0006-Keep-Wi-Fi-sharing-on-single-radio.patch)"
    LOG_STEP_OUT

    # Wi-Fi sharing now keeps the STA, but AOSP SoftApManager still drops it:
    # isBridgedApAvailable() (SoftApManager.java:1476) takes the single-AP branch
    # when ApConfigUtil.isStaWithBridgedModeSupported() is false. That helper ANDs
    # this Wifi-module resource with canDeviceSupportCreateTypeCombo({AP_BRIDGE,
    # STA}). The "STA iface exist but device doesn't support STA + Bridged AP" log
    # is printed only after isBridgedModeSupported() returned true, so the HAL
    # advertises AP_BRIDGE and the resource is the sole gate. Flip it in the Wifi
    # module's RRO so the STA stays up beside the SoftAP.
    LOG_STEP_IN "- Keeping the STA up beside the SoftAP (STA + bridged AP)"
    if DECODE_APK "product" "overlay/WifiOverlay.apk"; then
        WIFI_OVERLAY_VALS="$APKTOOL_DIR/product/overlay/WifiOverlay.apk/res/values"
        WIFI_OVERLAY_FLAG="config_wifiStaWithBridgedSoftApConcurrencySupported"
        mkdir -p "$WIFI_OVERLAY_VALS"
        [ -f "$WIFI_OVERLAY_VALS/bools.xml" ] || \
            cp "$SRC_DIR/unica/patches/product_feature/wifi/WifiOverlay.apk/res/values/bools.xml" \
               "$WIFI_OVERLAY_VALS/bools.xml"
        # The donor defines the flag somewhere under res/values; replace that
        # definition in place. Only when nothing defines it yet do we add it, so
        # we never clobber the overlay's other resources or emit a duplicate.
        WIFI_OVERLAY_DEF="$(grep -rl "name=\"$WIFI_OVERLAY_FLAG\"" "$WIFI_OVERLAY_VALS" 2>/dev/null | head -n 1)"
        WIFI_OVERLAY_DEF="${WIFI_OVERLAY_DEF:-$WIFI_OVERLAY_VALS/bools.xml}"
        if grep -q "name=\"$WIFI_OVERLAY_FLAG\"" "$WIFI_OVERLAY_DEF"; then
            sed -i -E "s#(<bool name=\"$WIFI_OVERLAY_FLAG\">)[^<]*(</bool>)#\1true\2#" "$WIFI_OVERLAY_DEF"
        else
            sed -i "s#</resources>#    <bool name=\"$WIFI_OVERLAY_FLAG\">true</bool>\n</resources>#" "$WIFI_OVERLAY_DEF"
        fi
    else
        LOGW "\033[0;33m! WifiOverlay.apk not found; STA blip fix not applied\033[0m"
    fi
    LOG_STEP_OUT

    # Flipping the Wifi-module resource is not enough on its own: the donor also
    # logs "supportBridgedApStaConcurrency() false,mWifichip:Broadcom,overlay:false"
    # from SemWifiApServiceImpl. That method ANDs ro.product.first_api_level >= 36
    # with the same Wifi resource and ORs the SemWifiApCust debug property, so on
    # this port (first_api_level 28) it is false and Samsung's own SoftAp path also
    # falls back to single-AP and drops the STA. Force the method to report the
    # combo as supported so the framework keeps the STA beside the SoftAP.
    SMALI_PATCH "system" "system/framework/semwifi-service.jar" \
        "smali/com/samsung/android/server/wifi/ap/SemWifiApServiceImpl.smali" \
        "return" "supportBridgedApStaConcurrency()Z" "true"
fi

if $SOURCE_SUPPORT_HOTSPOT_WPA3; then
    if ! $TARGET_SUPPORT_HOTSPOT_WPA3; then
        LOG_STEP_IN "- Applying Hotspot WPA3 patches"
        APPLY_PATCH "system" "system/framework/semwifi-service.jar" "$SRC_DIR/unica/patches/product_feature/wifi/semwifi-service.jar/0003-Disable-Hotspot-WPA3-support.patch"
        LOG_STEP_OUT
    fi
fi

if $SOURCE_SUPPORT_HOTSPOT_6GHZ; then
    if ! $TARGET_SUPPORT_HOTSPOT_6GHZ; then
        LOG_STEP_IN "- Applying Hotspot 6GHz patches"
        APPLY_PATCH "system" "system/framework/semwifi-service.jar" "$SRC_DIR/unica/patches/product_feature/wifi/semwifi-service.jar/0004-Disable-Hotspot-6GHz-support.patch"
        LOG_STEP_OUT
    fi
fi

if $SOURCE_SUPPORT_HOTSPOT_WIFI_6; then
    if ! $TARGET_SUPPORT_HOTSPOT_WIFI_6; then
        LOG_STEP_IN "- Applying Hotspot Wi-Fi 6 patches"
        APPLY_PATCH "system" "system/framework/semwifi-service.jar" "$SRC_DIR/unica/patches/product_feature/wifi/semwifi-service.jar/0004-Disable-Hotspot-6GHz-support.patch"
        APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH wifi/SecSettings.apk 0003-Disable-Hotspot-Wi-Fi-6.patch)"
        LOG_STEP_OUT
    fi
fi

if $SOURCE_SUPPORT_HOTSPOT_ENHANCED_OPEN; then
    if ! $TARGET_SUPPORT_HOTSPOT_ENHANCED_OPEN; then
        LOG_STEP_IN "- Applying Hotspot Enhanced Open patches"
        APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$(VERSIONED_PATCH wifi/SecSettings.apk 0004-Disable-Hotspot-Enhanced-Open.patch)"
        LOG_STEP_OUT
    fi
fi

if ! $SOURCE_AUDIO_SUPPORT_ACH_RINGTONE; then
    if $TARGET_AUDIO_SUPPORT_ACH_RINGTONE; then
        LOG_STEP_IN "- Applying ACH ringtone patches"
        if SMALI_ALREADY_HAS "system/framework/framework.jar/smali_classes3/com/samsung/android/audio/Rune.smali" \
            'sput-boolean v1, Lcom/samsung/android/audio/Rune;->SEC_AUDIO_SUPPORT_ACH_RINGTONE:Z' \
            'const/4 v1, 0x1'; then
            LOG "- ACH ringtone already enabled in the donor, skipping 0001"
        else
            APPLY_PATCH "system" "system/framework/framework.jar" "$SRC_DIR/unica/patches/product_feature/audio/framework.jar/0001-Enable-ACH-ringtone-support.patch"
        fi
        LOG_STEP_OUT
    fi
fi

if $SOURCE_AUDIO_SUPPORT_VIRTUAL_VIBRATION; then
    if ! $TARGET_AUDIO_SUPPORT_VIRTUAL_VIBRATION; then
        LOG_STEP_IN "Applying virtual vibration patches"
        APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" "$SRC_DIR/unica/patches/product_feature/audio/SecSettings.apk/0002-Disable-Virtual-Vibration-support.patch"
        LOG_STEP_OUT
    fi
fi
