if [[ $TARGET_SINGLE_SYSTEM_IMAGE == "qssi" || \
        $TARGET_SINGLE_SYSTEM_IMAGE == "essi" || \
        $TARGET_SINGLE_SYSTEM_IMAGE == "essi85" ]]; then
    LOG_STEP_IN "- Target device with 32-Bit HALs detected."

    MULTILIB_SOURCE="r11sxxx"
    if [[ "$TARGET_SINGLE_SYSTEM_IMAGE" == "essi85" ]]; then
        [ -n "${MULTILIB_FIRMWARE:-}" ] || \
            ABORT "MULTILIB_FIRMWARE is required for essi85"
        MULTILIB_SOURCE="$MULTILIB_FIRMWARE"
    fi

    LOG_STEP_IN "- Adding multilib system runtime from $MULTILIB_SOURCE"
    DELETE_FROM_WORK_DIR "system" "system/lib"
    ADD_TO_WORK_DIR "$MULTILIB_SOURCE" "system" "system/lib"

    # The 32-bit bionic and ICU are not loose in system/lib: they live inside
    # the multilib runtime/i18n APEXes, next to a 64-bit copy of themselves.
    # Swapping those APEXes in whole is only safe while the multilib and the
    # donor are the same generation: it also drags the multilib lib64 under the
    # donor framework, and once the donor crosses a generation (A17 / ICU 78,
    # bionic clone3/free_sized) that framework loses symbols it was built
    # against. An APEX cannot be edited in place (that breaks both of its
    # signatures) and this repo ships no APEX signer, so on a cross-generation
    # pairing keep the donor APEXes and graft only the 32-bit members as real
    # files -- the shape the Tethering compatibility layer already uses.
    if [[ -n "${MULTILIB_BUILD_API:-}" && \
            "${SOURCE_BUILD_API:-}" != "${MULTILIB_BUILD_API:-}" ]]; then
        LOG_STEP_IN "- Grafting the multilib 32-bit runtime (cross-generation)"

        if ! command -v debugfs > /dev/null; then
            ABORT "debugfs is required to graft the multilib 32-bit runtime"
        fi

        if [[ "$MULTILIB_SOURCE" == *"/"* ]]; then
            MULTILIB_FIRMWARE_PATH="$FW_DIR/$(cut -d "/" -f 1 -s <<< "$MULTILIB_SOURCE")_$(cut -d "/" -f 2 -s <<< "$MULTILIB_SOURCE")"
        else
            MULTILIB_FIRMWARE_PATH="$SRC_DIR/prebuilts/samsung/$MULTILIB_SOURCE"
        fi

        MULTILIB_RUNTIME_APEX="$MULTILIB_FIRMWARE_PATH/system/system/apex/com.android.runtime.apex"
        [ -f "$MULTILIB_RUNTIME_APEX" ] || \
            MULTILIB_RUNTIME_APEX="$MULTILIB_FIRMWARE_PATH/system/apex/com.android.runtime.apex"
        MULTILIB_I18N_APEX="$MULTILIB_FIRMWARE_PATH/system/system/apex/com.android.i18n.apex"
        [ -f "$MULTILIB_I18N_APEX" ] || \
            MULTILIB_I18N_APEX="$MULTILIB_FIRMWARE_PATH/system/apex/com.android.i18n.apex"

        [ -f "$MULTILIB_RUNTIME_APEX" ] || \
            ABORT "Multilib runtime APEX is missing: $MULTILIB_RUNTIME_APEX"
        [ -f "$MULTILIB_I18N_APEX" ] || \
            ABORT "Multilib i18n APEX is missing: $MULTILIB_I18N_APEX"

        mkdir -p "$TMP_DIR"
        MULTILIB_APEX_TMP="$(mktemp -d "$TMP_DIR/multilib-32bit.XXXXXX")"
        EVAL "unzip -j \"$MULTILIB_RUNTIME_APEX\" apex_payload.img -d \"$MULTILIB_APEX_TMP\""
        mkdir -p "$MULTILIB_APEX_TMP/i18n"
        EVAL "unzip -j \"$MULTILIB_I18N_APEX\" apex_payload.img -d \"$MULTILIB_APEX_TMP/i18n\""

        while read -r APEX_MEMBER SYSTEM_ENTRY APEX_UID APEX_GID MODE LABEL PAYLOAD; do
            [ -n "$APEX_MEMBER" ] || continue
            rm -f "$WORK_DIR/system/$SYSTEM_ENTRY"
            EVAL "debugfs -R \"dump -p $APEX_MEMBER $WORK_DIR/system/$SYSTEM_ENTRY\" \"$MULTILIB_APEX_TMP/$PAYLOAD\""
            SET_METADATA "system" "$SYSTEM_ENTRY" "$APEX_UID" "$APEX_GID" "$MODE" "$LABEL"
        done <<'EOF'
/bin/linker system/bin/linker 0 2000 755 u:object_r:system_linker_exec:s0 apex_payload.img
/bin/crash_dump32 system/bin/crash_dump32 0 2000 755 u:object_r:crash_dump_exec:s0 apex_payload.img
/lib/bionic/libc.so system/lib/libc.so 1000 1000 644 u:object_r:system_lib_file:s0 apex_payload.img
/lib/bionic/libm.so system/lib/libm.so 1000 1000 644 u:object_r:system_lib_file:s0 apex_payload.img
/lib/bionic/libdl.so system/lib/libdl.so 1000 1000 644 u:object_r:system_lib_file:s0 apex_payload.img
/lib/bionic/libdl_android.so system/lib/libdl_android.so 1000 1000 644 u:object_r:system_lib_file:s0 apex_payload.img
/lib/libc_malloc_debug.so system/lib/libc_malloc_debug.so 1000 1000 644 u:object_r:system_lib_file:s0 apex_payload.img
/lib/libc_malloc_hooks.so system/lib/libc_malloc_hooks.so 1000 1000 644 u:object_r:system_lib_file:s0 apex_payload.img
/lib/libandroidicu.so system/lib/libandroidicu.so 1000 1000 644 u:object_r:system_lib_file:s0 i18n/apex_payload.img
/lib/libicu.so system/lib/libicu.so 1000 1000 644 u:object_r:system_lib_file:s0 i18n/apex_payload.img
/lib/libicu_jni.so system/lib/libicu_jni.so 1000 1000 644 u:object_r:system_lib_file:s0 i18n/apex_payload.img
/lib/libicui18n.so system/lib/libicui18n.so 1000 1000 644 u:object_r:system_lib_file:s0 i18n/apex_payload.img
/lib/libicuuc.so system/lib/libicuuc.so 1000 1000 644 u:object_r:system_lib_file:s0 i18n/apex_payload.img
EOF
        # The 32-bit linker_asan is the linker itself on the multilib APEX
        # (bin/linker_asan -> linker). Recreate that here so it does not stay a
        # dangling symlink into the donor's now 64-bit runtime APEX.
        ln -sf "linker" "$WORK_DIR/system/system/bin/linker_asan"
        SET_METADATA "system" "system/bin/linker_asan" 0 0 755 "u:object_r:system_linker_exec:s0"
        rm -rf "$MULTILIB_APEX_TMP"
        LOG_STEP_OUT

        LOG_STEP_IN "- Adding the multilib bootstrap linker"
        for blob in "system/bin/bootstrap/linker" "system/bin/bootstrap/linker_asan"
        do
            DELETE_FROM_WORK_DIR "system" "$blob"
            ADD_TO_WORK_DIR "$MULTILIB_SOURCE" "system" "$blob"
        done
        LOG_STEP_OUT

        unset MULTILIB_FIRMWARE_PATH MULTILIB_RUNTIME_APEX MULTILIB_I18N_APEX
        unset MULTILIB_APEX_TMP APEX_MEMBER SYSTEM_ENTRY APEX_UID APEX_GID MODE LABEL PAYLOAD
    else
        LOG_STEP_IN "- Adding the multilib runtime and i18n APEXes"

        BLOBS_LIST="
        system/apex/com.android.i18n.apex
        system/apex/com.android.runtime.apex
        system/bin/bootstrap/linker
        system/bin/bootstrap/linker_asan
        "
        if [[ "$TARGET_SINGLE_SYSTEM_IMAGE" != "essi85" ]]; then
            # The legacy Android 15 source module carried its matching tzdata APEX.
            # The essi85 donor already supplies an API 36 architecture-neutral one.
            BLOBS_LIST+=" system/apex/com.google.android.tzdata6.apex"
        fi
        for blob in $BLOBS_LIST
        do
            DELETE_FROM_WORK_DIR "system" "$blob"
            ADD_TO_WORK_DIR "$MULTILIB_SOURCE" "system" "$blob"
        done
        LOG_STEP_OUT

        LOG_STEP_IN "- Creating symlinks"
        ln -sf "/apex/com.android.runtime/bin/linker" "$WORK_DIR/system/system/bin/linker"
        ln -sf "/apex/com.android.runtime/bin/linker" "$WORK_DIR/system/system/bin/linker_asan"
        SET_METADATA "system" "system/bin/linker" 0 0 755 "u:object_r:system_linker_exec:s0"
        SET_METADATA "system" "system/bin/linker_asan" 0 0 755 "u:object_r:system_linker_exec:s0"

        ln -sf "/apex/com.android.runtime/lib/bionic/libc.so" "$WORK_DIR/system/system/lib/libc.so"
        ln -sf "/apex/com.android.runtime/lib/bionic/libdl.so" "$WORK_DIR/system/system/lib/libdl.so"
        ln -sf "/apex/com.android.runtime/lib/bionic/libdl_android.so" "$WORK_DIR/system/system/lib/libdl_android.so"
        ln -sf "/apex/com.android.runtime/lib/bionic/libm.so" "$WORK_DIR/system/system/lib/libm.so"
        SET_METADATA "system" "system/lib/libc.so" 0 0 644 "u:object_r:system_lib_file:s0"
        SET_METADATA "system" "system/lib/libdl.so" 0 0 644 "u:object_r:system_lib_file:s0"
        SET_METADATA "system" "system/lib/libdl_android.so" 0 0 644 "u:object_r:system_lib_file:s0"
        SET_METADATA "system" "system/lib/libm.so" 0 0 644 "u:object_r:system_lib_file:s0"
        LOG_STEP_OUT
    fi

    LOG_STEP_IN "- Setting props"
    SET_PROP "vendor" "ro.vendor.product.cpu.abilist" "arm64-v8a"
    SET_PROP "vendor" "ro.vendor.product.cpu.abilist32" ""
    SET_PROP "vendor" "ro.vendor.product.cpu.abilist64" "arm64-v8a"
    SET_PROP "vendor" "ro.zygote" "zygote64"
    SET_PROP "vendor" "dalvik.vm.dex2oat64.enabled" "true"
    LOG_STEP_OUT

    unset MULTILIB_SOURCE BLOBS_LIST blob
    LOG_STEP_OUT
else
    LOG "- Target device does not use 32-Bit HALs. Ignoring."
fi
