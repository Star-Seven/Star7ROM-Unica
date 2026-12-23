# Weather wallpaper menu: restore aicore's FEATURE_WALLPAPER + FEATURE_DOWNLOAD.
#
# RE of 3.0.02.x (androguard) shows the menu is gated by two registrations in
# SupportedFeatureProvider:
#   1. FEATURE_WALLPAPER comes from the selected chipset's `features` in
#      assets/versionConfig.json. The 9.5 (S948B) donor resolves the Exynos 9825
#      to a chipset entry that lacks it - the "generic" fallback is empty and
#      "sc8380" omits it - so 壁纸和风格→更换壁纸 has no 天气壁纸 menu even though
#      every other leg (aicore present, VisionModel stub, GENWEATHER) is in place.
#      Swapping in an S24-era aicore that declared FEATURE_WALLPAPER made the
#      menu appear immediately (2.0.05.17 device evidence).
#   2. FEATURE_DOWNLOAD is skipped on China builds: when
#      ro.csc.countryiso_code == "CN" (the CHC / variant-china build this ROM
#      targets), onCreate() jumps over the FEATURE_DOWNLOAD/FEATURE_PFD_AWARE
#      puts. The CN unlock reference gates the menu on both features being true,
#      so it never appears even after (1). The CN-skip goto/16 is NOPed in
#      classes.dex so download registration is unconditional.
#
# The shared script patches versionConfig.json + classes.dex in place and
# re-signs with the platform key: same donor version, no cross-version swap,
# DEX Adler32 checksum recomputed, idempotent. The VisionModel stub is enough
# for the menu - model download is a separate step. Skips (keeps the stock
# signature) when the donor already registers both features.
AICORE_APK="$WORK_DIR/system/system/priv-app/SamsungAiCore/SamsungAiCore.apk"

if [ ! -f "$AICORE_APK" ]; then
    LOGW "- SamsungAiCore.apk not found; skipping weather-wallpaper aicore patch"
    unset AICORE_APK
    return 0
fi

if python3 "$SRC_DIR/scripts/patch_aicore_versionconfig.py" --check "$AICORE_APK"; then
    LOG "- aicore already registers FEATURE_WALLPAPER on every chipset and FEATURE_DOWNLOAD is unconditional; no patch needed"
    unset AICORE_APK
    return 0
fi

LOG "- Patching aicore versionConfig.json (FEATURE_WALLPAPER) + classes.dex (CN gate)"
EVAL "python3 \"$SRC_DIR/scripts/patch_aicore_versionconfig.py\" \"$AICORE_APK\"" || return 1

# The donor firmware pre-compiles SamsungAiCore into oat/; the patched (and
# re-signed) APK invalidates that, so drop it (plus a stale .prof) to force ART
# to re-verify / re-compile against the new classes.dex and signature. Same
# convention as the SamsungCamera / PhotoRemasterService patches.
DELETE_FROM_WORK_DIR "system" "system/priv-app/SamsungAiCore/oat" --optional
rm -f "$WORK_DIR/system/system/priv-app/SamsungAiCore/SamsungAiCore.apk.prof"

CERT_PREFIX="aosp"
$ROM_IS_OFFICIAL && CERT_PREFIX="star7"

LOG "- Signing aicore (the patch invalidated the stock signature)"
EVAL "zipalign -p 4 \"$AICORE_APK\" \"$AICORE_APK.aligned\"" || return 1
EVAL "signapk \"$SRC_DIR/security/${CERT_PREFIX}_platform.x509.pem\" \"$SRC_DIR/security/${CERT_PREFIX}_platform.pk8\" \"$AICORE_APK.aligned\" \"$AICORE_APK.signed\"" || return 1
mv -f "$AICORE_APK.signed" "$AICORE_APK"
rm -f "$AICORE_APK.aligned"

unset AICORE_APK CERT_PREFIX