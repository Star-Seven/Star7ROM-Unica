if [ ! -f "$WORK_DIR/system/system/lib64/libbluetooth_jni.so" ]; then
    BT_APEX="$WORK_DIR/system/system/apex/com.android.btservices.apex"
    if [ ! -f "$BT_APEX" ]; then
        BT_APEX="$WORK_DIR/system/system/apex/com.android.bt.apex"
    fi
    [ -f "$BT_APEX" ] || ABORT "Bluetooth APEX not found"

    LOG_STEP_IN "- Extracting libbluetooth_jni.so from $(basename "$BT_APEX")"

    [ -d "$TMP_DIR" ] && EVAL "rm -rf \"$TMP_DIR\""
    mkdir -p "$TMP_DIR"

    EVAL "unzip -j \"$BT_APEX\" \"apex_payload.img\" -d \"$TMP_DIR\""

    if ! sudo -n true &> /dev/null; then
        LOG "\033[0;33m! Asking user for sudo password\033[0m"
        if ! sudo -v 2> /dev/null; then
            ABORT "Root permissions are required to unpack APEX image"
        fi
    fi

    mkdir -p "$TMP_DIR/tmp_out"
    EVAL "sudo mount -o ro \"$TMP_DIR/apex_payload.img\" \"$TMP_DIR/tmp_out\""
    EVAL "sudo cat \"$TMP_DIR/tmp_out/lib64/libbluetooth_jni.so\" > \"$WORK_DIR/system/system/lib64/libbluetooth_jni.so\""

    EVAL "sudo umount \"$TMP_DIR/tmp_out\""
    rm -rf "$TMP_DIR"

    SET_METADATA "system" "system/lib64/libbluetooth_jni.so" 0 0 644 "u:object_r:system_lib_file:s0"

    LOG_STEP_OUT
fi

BT_LIB="$WORK_DIR/system/system/lib64/libbluetooth_jni.so"
BT_PATCHED=false
BT_PATCHES=(
    "480500352800805228cb1e39|2a0000142800805228cb1e39"
    "4805003528008052284b1e39|2a00001428008052284b1e39"
    "28ab5e394805003528008052|28ab5e392a00001428008052"
    "280b5d394805003528008052|280b5d392a00001428008052"
    "97753948050037360080|9775392a000014360080"
    "97773948050037360080|9777392a000014360080"
    "3a009048050037330080|3a00902a000014330080"
    "f6713948050037330080|f671392a000014330080"
    "f6733948050037330080|f673392a000014330080"
    "76743948050037330080|7674392a000014330080"
    # A17 (S721BXXUEEZIF) re-derivation of the above. The gate is the same
    # `ldrb w8,[x20,#imm] / tbnz w8,#0,<+0xa8> / mov w19,#1 / strb w19,[x20,#imm]`
    # sequence, but the donor renamed the field and moved the branch displacement,
    # so none of the A16 patterns match. Verified by disassembly: the 42
    # instructions between the branch and its target are identical modulo
    # relocated immediates, and the pattern is unique in the A17 library.
    "8856523948050037330080|885652392a000014330080"
    # One UI 9.5 Beta 2 (S948BXXU6ZZKU). The BT APEX moved both A2DP
    # session-start sites; these windows are unique in the ZZKU
    # libbluetooth_jni.so (24 and 16 bytes).
    "5f2403d56a76ef173f2303d55e8600f8fd7bbba9fc0b00f9|5f2403d56a76ef173f2303d5bf2303d5c0035fd61f2003d5"
    "08e15b391f0500718100005488f50594|08e15b391f0500710400001488f50594"
    # One UI 9.5 Beta 3 (S948BXXU7ZZLC). The BT APEX moved both A2DP sites
    # again; the ZZKU windows all miss. The first window returns from
    # btif_a2dp_audio_interface_start_session before it touches the stack
    # (paciasp/autiasp/ret); the second turns the source-start gate's b.ne into
    # b. Both windows are unique in the ZZLC libbluetooth_jni.so (40 and 16
    # bytes).
    "3f2303d55e8600f8fd7bbba9fc0b00f9f85f02a9f65703a9f44f04a9fd030091ff0307d155d03bd5|3f2303d5bf2303d5c0035fd61f2003d5f85f02a9f65703a9f44f04a9fd030091ff0307d155d03bd5"
    "08a15e391f05007181000054f1f60594|08a15e391f05007104000014f1f60594"
    # One UI 9.5 Beta 3 S948B (ZZLC/ZZLF share one lib, sha256
    # 1cf91b20…): the pairing-clear gate that upstream 3arthur6 neutralises.
    # This is the same `ldrb w8,[x20,#imm] / tbnz w8,#0 / mov w19,#1 /
    # strb w19,[x20,#imm]` shape as the A16/A17 windows, but the field moved to
    # #0x8d0 and the displacement to +0x90, so every older pattern misses and
    # the stock "clear pairings on boot" step stayed live. Verified: the
    # upstream API-36 FROM matches the stock lib, the TO does not, and this
    # window is unique (1 hit, 0 already-patched).
    "884263398804003733008052|884263392400001433008052"
)

for BT_PATCH in "${BT_PATCHES[@]}"; do
    BT_FROM="${BT_PATCH%%|*}"
    BT_TO="${BT_PATCH##*|}"

    # Byte-aligned probes: a continuous-hex search could match at an odd nibble
    # offset and misread an unpatched library as already patched.
    if python3 "$SRC_DIR/scripts/utils/hex_patch.py" --contains "$BT_LIB" "$BT_TO"; then
        LOG "\033[0;33m! Bluetooth library already patched\033[0m"
        BT_PATCHED=true
        continue
    elif python3 "$SRC_DIR/scripts/utils/hex_patch.py" --contains "$BT_LIB" "$BT_FROM"; then
        HEX_PATCH "$BT_LIB" "$BT_FROM" "$BT_TO"
        BT_PATCHED=true
    fi
done

if ! $BT_PATCHED; then
    LOGW "\033[0;31m! No Bluetooth Library Patcher pattern matched, skipping\033[0m"
fi

unset BT_LIB BT_PATCHED BT_PATCHES BT_PATCH BT_FROM BT_TO
