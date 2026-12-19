#!/usr/bin/env bash

# Star7ROM UN1CA-exclusive Settings UI (SecSettings overlay + hooks).
#
# This merges the io.mesalabs.unica.* settings controllers and native XML pages
# into SecSettings and registers the entry points.
#
# The framework.jar / services.jar backends (PIF, keybox, HMA, gamesprops,
# Google Photos unlimited storage, secure-screenshot disable, app downgrade,
# target-SDK bypass, screen-capture-detection disable, ASKS disable, live
# blur/launcher animation via props) and the Multi Sound 5+ apps limit ship as
# literal patches under smali/ and are applied by apply_modules right after
# this script runs. Any hunk that drifts against the S721B source is skipped
# and reported in $OUT_DIR/skipped_patches.tsv (see README.md "Phase 4").

LOG_STEP_IN "- Applying Star7ROM (UN1CA-exclusive) Settings UI"

DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"

# Merge the UN1CA Settings overlay and apply the SecSettings hook points.
python3 "$MODPATH/prepare.py" \
    "$MODPATH" \
    "$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk" \
    "${TARGET_CODENAME:-d2xks}" || exit 1

# Route Bixby key single/double/hold presses through the UN1CA activity.
python3 "$MODPATH/patch_bixby.py" \
    "$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk/smali_classes4" || exit 1

# Register the top-level entry in Settings search.
if [ -f "$WORK_DIR/system/system/priv-app/SecSettingsIntelligence/SecSettingsIntelligence.apk" ]; then
    DECODE_APK "system" "system/priv-app/SecSettingsIntelligence/SecSettingsIntelligence.apk"
    python3 "$MODPATH/patch_search.py" \
        "$APKTOOL_DIR/system/priv-app/SecSettingsIntelligence/SecSettingsIntelligence.apk" || exit 1
fi

# Props the (unused) About screen would read (ro.star7rom.* already carries
# version/commit). The top-page About category is removed; keep the codename
# 9.5-aware in case it is ever re-enabled.
SET_PROP "system" "ro.star7rom.device" "${TARGET_CODENAME:-d2xks}"
if [[ "${BUILD_ONEUI_95:-false}" == "true" ]]; then
    SET_PROP "system" "ro.star7rom.codename" "OneUI9.5"
else
    SET_PROP "system" "ro.star7rom.codename" "OneUI9"
fi
SET_PROP "system" "ro.star7rom.channel" "official"
SET_PROP "system" "ro.star7rom.build_date" "$(date -u +%Y-%m-%d)"
SET_PROP "system" "ro.star7rom.build.date" "$(date -u +%Y-%m-%d)"

# Hook every Application creation through SamsungPropsHooks so per-package
# props (PIF / keybox / HMA / gamesprops / Google Photos...) can be spoofed.
# The wrapped class is added by smali/framework/framework.jar/0002; a drift on
# S721B leaves framework.jar at stock and is reported in skipped_patches.tsv.
#
# Instrumentation lives in a full primary DEX on one-ui95 (65,536 method_ids),
# so knoxpatch relocates it to the highest smali_classesN and SMALI_PATCH
# follows that copy. If knoxpatch is disabled the class stays in smali/ and a
# full primary DEX cannot encode the hook reference - skip rather than overflow.
SMS_INSTR="$APKTOOL_DIR/system/framework/framework.jar/smali/android/app/Instrumentation.smali"
SMS_L1_METHODS=""
if [ -f "$APKTOOL_DIR/system/framework/.framework.jar.dex_cache/classes.dex" ]; then
    SMS_L1_METHODS="$(python3 -c 'import struct,sys;d=open(sys.argv[1],"rb").read(0x5c);print(struct.unpack_from("<I",d,0x58)[0])' "$APKTOOL_DIR/system/framework/.framework.jar.dex_cache/classes.dex")"
fi
if [ -f "$WORK_DIR/system/system/framework/framework.jar" ] && \
    { [ ! -f "$SMS_INSTR" ] || [ "$SMS_L1_METHODS" != "65536" ]; }; then
    SMALI_PATCH "system" "system/framework/framework.jar" \
        "smali/android/app/Instrumentation.smali" "replace" \
        'newApplication(Ljava/lang/Class;Landroid/content/Context;)Landroid/app/Application;' \
        'invoke-virtual {p0, p1}, Landroid/app/Application;->attach(Landroid/content/Context;)V' \
        '    invoke-virtual {p0, p1}, Landroid/app/Application;->attach(Landroid/content/Context;)V\n\n    invoke-static {p1}, Lio/mesalabs/unica/SamsungPropsHooks;->init(Landroid/content/Context;)V' \
        > /dev/null
    SMALI_PATCH "system" "system/framework/framework.jar" \
        "smali/android/app/Instrumentation.smali" "replace" \
        'newApplication(Ljava/lang/ClassLoader;Ljava/lang/String;Landroid/content/Context;)Landroid/app/Application;' \
        'invoke-virtual {p0, p3}, Landroid/app/Application;->attach(Landroid/content/Context;)V' \
        '    invoke-virtual {p0, p3}, Landroid/app/Application;->attach(Landroid/content/Context;)V\n\n    invoke-static {p3}, Lio/mesalabs/unica/SamsungPropsHooks;->init(Landroid/content/Context;)V' \
        > /dev/null
elif [ -f "$WORK_DIR/system/system/framework/framework.jar" ] && [ -f "$SMS_INSTR" ]; then
    LOGW "SamsungPropsHooks Instrumentation hooks skipped: primary DEX is full (65536) and Instrumentation not relocated; the hook reference cannot be encoded"
fi

LOG_STEP_OUT
