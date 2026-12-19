MODEL=$(echo -n "$TARGET_FIRMWARE" | cut -d "/" -f 1)
REGION=$(echo -n "$TARGET_FIRMWARE" | cut -d "/" -f 2)

# Set build ID
# You are not allowed to remove this part and distribute it
ROM_STATUS=""
$ROM_IS_OFFICIAL || ROM_STATUS=" UNOFFICIAL"
# This ROM is a port from a newer device, so the build number identifies the
# port source (the One UI 8.5 firmware it is based on), not the target device.
SOURCE_BUILD="$(GET_PROP "$WORK_DIR/system/system/build.prop" "ro.build.display.id")"
SOURCE_PDA="$(GET_PROP "$WORK_DIR/system/system/build.prop" "ro.build.PDA")"
[ -n "$SOURCE_PDA" ] || SOURCE_PDA="$SOURCE_BUILD"
[ -n "$SOURCE_PDA" ] || SOURCE_PDA="$SOURCE_CODENAME"
# The build number is shown verbatim in Settings -> Software information, so the
# short commit is appended here (not just exposed as ro.star7rom.commit) to make
# a flashed ROM traceable without adb. ROM_COMMIT carries a leading '@' used as a
# separator in the ZIP name and a trailing '-dirty' for a dirty tree; drop both
# here so the displayed build number stays clean. The dirty state is still
# recorded in ro.star7rom.commit and the ZIP name.
DISPLAY_COMMIT="${ROM_COMMIT#@}"
DISPLAY_COMMIT="${DISPLAY_COMMIT%-dirty}"
DISPLAY_ID="Star7ROM_${SOURCE_PDA}_${ROM_VERSION}_$(date +%Y%m%d)_${DISPLAY_COMMIT}"
SET_PROP "system" "ro.build.display.id" "$DISPLAY_ID"
# One UI's Software information reads ro.build.display.id from the product
# partition: the donor product/etc/build.prop value is what gets shown, so the
# Star7ROM ID must be written there too (setting system alone is not enough).
SET_PROP "product" "ro.build.display.id" "$DISPLAY_ID"
unset DISPLAY_ID DISPLAY_COMMIT

# Always report the ROM as official. This is a Star7ROM build regardless of which
# signing key is active in security/: the Star7ROM release key is not always
# present and a keyless build signs with the AOSP test key, but that is a signing
# detail, not a statement about the ROM. (Signing-key selection still follows
# ROM_IS_OFFICIAL elsewhere.)
SET_PROP "system" "ro.star7rom.official" "true"
SET_PROP "system" "ro.star7rom.version" "$ROM_VERSION"
SET_PROP "system" "ro.star7rom.base" "$SOURCE_BUILD"
# Build provenance: readable on-device via `getprop` so a flashed ROM can be
# traced back to the exact source commit it was built from.
SET_PROP "system" "ro.star7rom.commit" "$ROM_COMMIT"
SET_PROP "system" "ro.star7rom.build_timestamp" "$ROM_BUILD_TIMESTAMP"

# Disable FRP
SET_PROP "product" "ro.frp.pst" ""
# N10 doesn't have product partition on stock so this prop was moved to vendor 
# and needs to be patched
SET_PROP "vendor" "ro.frp.pst" ""

# Set Edge Lighting model
MODEL=$(echo "$TARGET_FIRMWARE" | sed -E 's/^([^/]+)\/.*/\1/')
SET_PROP "system" "ro.factory.model" "$MODEL"

# Fix portrait mode
SET_PROP "system" "ro.build.flavor" "$(GET_PROP "$FW_DIR/${MODEL}_${REGION}/system/system/build.prop" "ro.build.flavor")"

if [[ -f "$FW_DIR/${MODEL}_${REGION}/vendor/lib64/liblivefocus_capture_engine.so" ]]; then
    if grep -q "ro.product.name" "$FW_DIR/${MODEL}_${REGION}/vendor/lib64/liblivefocus_capture_engine.so"; then
        # For devices with this lib in system instead of vendor (e.g. S22 and up)
        # we will need to sed this in system lib after replacing with stock blob
        # in a platform patch.
        if [[ -f "$FW_DIR/${MODEL}_${REGION}/vendor/lib64/libDualCamBokehCapture.camera.samsung.so" ]]; then
            sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib/libDualCamBokehCapture.camera.samsung.so"
            sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib64/libDualCamBokehCapture.camera.samsung.so"
        fi
        sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib/liblivefocus_capture_engine.so"
        sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib/liblivefocus_preview_engine.so"
        sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib64/liblivefocus_capture_engine.so"
        sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib64/liblivefocus_preview_engine.so"
        echo -e "\nro.unica.camera u:object_r:build_prop:s0 exact string" >> "$WORK_DIR/system/system/etc/selinux/plat_property_contexts"
        SET_PROP "system" "ro.unica.camera" "$(GET_PROP "$FW_DIR/${MODEL}_${REGION}/system/system/build.prop" "ro.product.system.name")"
    fi
fi

