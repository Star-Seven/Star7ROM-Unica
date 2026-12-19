[ -f "$SRC_DIR/unica/debloat.sh" ] && source "$SRC_DIR/unica/debloat.sh"
[ -f "$SRC_DIR/platform/$TARGET_PLATFORM/debloat.sh" ] && source "$SRC_DIR/platform/$TARGET_PLATFORM/debloat.sh"
[ -f "$SRC_DIR/target/$TARGET_CODENAME/debloat.sh" ] && source "$SRC_DIR/target/$TARGET_CODENAME/debloat.sh"

_DEBLOAT_ENTRIES()
{
    sed -e "s/#.*$//" -e "s/^[[:space:]]*//" -e "s/[[:space:]]*$//" -e "/^$/d" <<< "$1" | sort -u
}

ODM_DEBLOAT="$(_DEBLOAT_ENTRIES "$ODM_DEBLOAT")"
PRODUCT_DEBLOAT="$(_DEBLOAT_ENTRIES "$PRODUCT_DEBLOAT")"
SYSTEM_DEBLOAT="$(_DEBLOAT_ENTRIES "$SYSTEM_DEBLOAT")"
SYSTEM_EXT_DEBLOAT="$(_DEBLOAT_ENTRIES "$SYSTEM_EXT_DEBLOAT")"
VENDOR_DEBLOAT="$(_DEBLOAT_ENTRIES "$VENDOR_DEBLOAT")"
PRISM_DEBLOAT="$(_DEBLOAT_ENTRIES "$PRISM_DEBLOAT")"
OPTICS_DEBLOAT="$(_DEBLOAT_ENTRIES "$OPTICS_DEBLOAT")"

[ "$ODM_DEBLOAT" ] && xargs -I "{}" -P "$(nproc)" \
    bash -c 'source "$SRC_DIR/scripts/utils/module_utils.sh"; DELETE_FROM_WORK_DIR "odm" "$1" --optional' "bash" "{}" \
    <<< "$ODM_DEBLOAT"
[ "$PRODUCT_DEBLOAT" ] && xargs -I "{}" -P "$(nproc)" \
    bash -c 'source "$SRC_DIR/scripts/utils/module_utils.sh"; DELETE_FROM_WORK_DIR "product" "$1" --optional' "bash" "{}" \
    <<< "$PRODUCT_DEBLOAT"
[ "$SYSTEM_DEBLOAT" ] && xargs -I "{}" -P "$(nproc)" \
    bash -c 'source "$SRC_DIR/scripts/utils/module_utils.sh"; DELETE_FROM_WORK_DIR "system" "$1" --optional' "bash" "{}" \
    <<< "$SYSTEM_DEBLOAT"
[ "$SYSTEM_EXT_DEBLOAT" ] && xargs -I "{}" -P "$(nproc)" \
    bash -c 'source "$SRC_DIR/scripts/utils/module_utils.sh"; DELETE_FROM_WORK_DIR "system_ext" "$1" --optional' "bash" "{}" \
    <<< "$SYSTEM_EXT_DEBLOAT"
[ "$VENDOR_DEBLOAT" ] && xargs -I "{}" -P "$(nproc)" \
    bash -c 'source "$SRC_DIR/scripts/utils/module_utils.sh"; DELETE_FROM_WORK_DIR "vendor" "$1" --optional' "bash" "{}" \
    <<< "$VENDOR_DEBLOAT"
[ "$PRISM_DEBLOAT" ] && xargs -I "{}" -P "$(nproc)" \
    bash -c 'source "$SRC_DIR/scripts/utils/module_utils.sh"; DELETE_FROM_WORK_DIR "prism" "$1" --optional' "bash" "{}" \
    <<< "$PRISM_DEBLOAT"
[ "$OPTICS_DEBLOAT" ] && xargs -I "{}" -P "$(nproc)" \
    bash -c 'source "$SRC_DIR/scripts/utils/module_utils.sh"; DELETE_FROM_WORK_DIR "optics" "$1" --optional' "bash" "{}" \
    <<< "$OPTICS_DEBLOAT"
