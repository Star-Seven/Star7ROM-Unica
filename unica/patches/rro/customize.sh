if [[ -d "$SRC_DIR/target/$TARGET_CODENAME/overlay" ]]; then
    # The overlay APK is named after the *donor* codename (framework-res__r12sxxx
    # for the 9.0 donor), so a different donor silently produced a hardcoded
    # path that does not exist. Resolve the one the work dir actually carries.
    FRAMEWORK_OVERLAY="$(find "$WORK_DIR/product/overlay" -maxdepth 1 \
        -name "framework-res__*__auto_generated_rro_product.apk" -printf "%f\n" 2> /dev/null | head -n 1)"
    if [ -n "$FRAMEWORK_OVERLAY" ] && DECODE_APK "product" "overlay/$FRAMEWORK_OVERLAY"; then
        LOG "- Applying stock overlay configs to $FRAMEWORK_OVERLAY"
        rm -rf "$APKTOOL_DIR/product/overlay/$FRAMEWORK_OVERLAY/res"
        cp -a --preserve=all \
            "$SRC_DIR/target/$TARGET_CODENAME/overlay" \
            "$APKTOOL_DIR/product/overlay/$FRAMEWORK_OVERLAY/res"
    else
        LOGW "\033[0;33m! Framework overlay not found; target overlay configs not applied\033[0m"
    fi
    unset FRAMEWORK_OVERLAY
fi

SYSTEMUI_OVERLAY="$(find "$WORK_DIR/product/overlay" -maxdepth 1 \
    -name "SystemUI__*__auto_generated_rro_product.apk" -printf "%f\n" 2> /dev/null | head -n 1)"
if [ -n "$SYSTEMUI_OVERLAY" ] && DECODE_APK "product" "overlay/$SYSTEMUI_OVERLAY"; then
    SYSTEMUI_OVERLAY_DIR="$APKTOOL_DIR/product/overlay/$SYSTEMUI_OVERLAY/res"
    sed -i -e "/config_enableDisplayCutoutProtection/d" -e "/config_enableRoundedCorner/d" \
        "$SYSTEMUI_OVERLAY_DIR/values/bools.xml"
    # These three only exist in the 9.0 donor's overlay; removing an absent file
    # aborts the module, so gate each removal on its presence.
    for OVERLAY_FILE in values/dimens.xml values/public.xml drawable/rounded.xml; do
        rm -f "$SYSTEMUI_OVERLAY_DIR/$OVERLAY_FILE"
    done
    unset SYSTEMUI_OVERLAY_DIR OVERLAY_FILE
else
    LOGW "\033[0;33m! SystemUI overlay not found; cutout/rounded-corner overrides not applied\033[0m"
fi
unset SYSTEMUI_OVERLAY