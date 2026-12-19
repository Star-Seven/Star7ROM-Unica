DECODE_APK "system" "system/framework/framework.jar"
# The build rebuilds every smali tree into the dex named by its dex map, so the
# tree count must stay at the donor's seven. Upstream moves BaseBundle into a
# new classes8 tree for headroom; here BaseBundle is only 114 methods and
# classes3 stays at 65374 method ids after patching, so the move is not needed.
APPLY_PATCH "system" "system/framework/framework.jar" \
    "$MODPATH/helpers/framework.jar/0001-Introduce-KeyboxImitationHooks.patch"
for KEYBOX_PATCH in \
    0001-Introduce-KeyboxImitationHooks.patch \
    0002-Disable-MGF-digest-param-omit.patch \
    0003-Keep-Fabric-Escrow-attestation-in-real-keystore.patch; do
    P="$MODPATH/framework.jar/$KEYBOX_PATCH"
    if [ "${SOURCE_API_LEVEL:-0}" -ge 37 ] && [ -f "$MODPATH/framework.jar/oneui95/$KEYBOX_PATCH" ]; then
        # One UI 9.5 moved Keystore2 and KeymasterUtils out of smali_classes2/3
        # into classes.dex/4 (smali_classes4); use the rebased copy when present.
        P="$MODPATH/framework.jar/oneui95/$KEYBOX_PATCH"
    fi
    APPLY_PATCH "system" "system/framework/framework.jar" "$P"
done
unset KEYBOX_PATCH P

# The One UI 9.5 donor packs framework logical DEX 4 (smali_classes4) within a
# hair of the 65536 method cap: 55477 definitions plus ~10k cross-dex method
# references, so the assembler overflows ("Unsigned short value out of range")
# after the hooks above add ~12 references inside those classes. Relocating
# only classes that c4 consumers keep referencing does not drop the IDs (the
# triples survive as cross-dex references), so spill a self-contained subsystem
# that nothing here calls: android.renderscript has been dead since Android 12
# and its whole package moves to smali_classes7, which has ~29k definitions of
# headroom. Same spill pattern as knoxpatch (Instrumentation -> smali_classes7).
FRAME_DIR="$APKTOOL_DIR/system/framework/framework.jar"
RS_SRC="$FRAME_DIR/smali_classes4/android/renderscript"
if [ "${SOURCE_API_LEVEL:-0}" -ge 37 ] && [ -d "$RS_SRC" ]; then
    if [ -d "$FRAME_DIR/smali_classes7" ]; then
        LOG "- Relocating android/renderscript out of the full smali_classes4"
        mkdir -p "$FRAME_DIR/smali_classes7/android"
        mv -f "$RS_SRC" "$FRAME_DIR/smali_classes7/android/renderscript"
    else
        LOGE "smali_classes4 is full but smali_classes7 is missing; cannot spill android/renderscript"
        exit 1
    fi
fi
unset FRAME_DIR RS_SRC
