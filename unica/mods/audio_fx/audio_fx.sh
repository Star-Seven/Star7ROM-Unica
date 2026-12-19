# Target audio FX matching, ported from UN1CA stock_blobs.
#
# The donor's SoundAlive wrapper and processing library must match the target
# firmware. Otherwise the app talks to a newer FX library than the target
# vendor/tuning expects (e.g. S721B/S711B ver800/ver500 against d2xks ver400).
# Best-effort: if the target side is missing, keep the donor library instead of
# deleting it and breaking audio.

AUDIO_FX_DIRS="lib lib64 lib/soundfx lib64/soundfx"

_AUDIO_FX_PATHS()
{
    local PARTITION="$1"
    if [ "$PARTITION" = "system" ]; then
        AUDIO_FX_SRC_ROOT="$WORK_DIR/system/system"
        AUDIO_FX_TGT_ROOT="$TARGET_FIRMWARE_PATH/system/system"
        AUDIO_FX_PREFIX="system"
    else
        AUDIO_FX_SRC_ROOT="$WORK_DIR/$PARTITION"
        AUDIO_FX_TGT_ROOT="$TARGET_FIRMWARE_PATH/$PARTITION"
        AUDIO_FX_PREFIX=""
    fi
}

_AUDIO_FX_PATH()
{
    local DIR="$1"
    local FILE="$2"
    if [ -n "$AUDIO_FX_PREFIX" ]; then
        printf '%s/%s/%s\n' "$AUDIO_FX_PREFIX" "$DIR" "$FILE"
    else
        printf '%s/%s\n' "$DIR" "$FILE"
    fi
}

MATCH_TARGET_AUDIO_FX_LIB()
{
    local PARTITION="$1"
    local WRAPPER_PATTERN="$2"
    local LIB_PATTERN="$3"
    local TARGET_LIBS=""
    local TARGET_WRAPPERS=""
    local d f path

    _AUDIO_FX_PATHS "$PARTITION"
    if [ -z "${TARGET_FIRMWARE_PATH:-}" ] || [ ! -d "$AUDIO_FX_TGT_ROOT" ]; then
        LOGW "Target $PARTITION tree missing; cannot match $LIB_PATTERN"
        return 0
    fi

    for d in $AUDIO_FX_DIRS; do
        [ -d "$AUDIO_FX_TGT_ROOT/$d" ] || continue
        for f in $(find "$AUDIO_FX_TGT_ROOT/$d" -maxdepth 1 \
                \( -type f -o -type l \) -name "$LIB_PATTERN" -printf '%f\n' 2>/dev/null | sort); do
            TARGET_LIBS="$TARGET_LIBS $(_AUDIO_FX_PATH "$d" "$f")"
        done
        for f in $(find "$AUDIO_FX_TGT_ROOT/$d" -maxdepth 1 \
                \( -type f -o -type l \) -name "$WRAPPER_PATTERN" -printf '%f\n' 2>/dev/null | sort); do
            TARGET_WRAPPERS="$TARGET_WRAPPERS $(_AUDIO_FX_PATH "$d" "$f")"
        done
    done

    if [ -z "$TARGET_LIBS" ]; then
        LOGW "Target $PARTITION has no $LIB_PATTERN; keeping donor libraries"
        return 0
    fi
    if [ -z "$TARGET_WRAPPERS" ]; then
        LOGW "Target $PARTITION has no $WRAPPER_PATTERN; keeping donor wrapper"
        return 0
    fi

    for d in $AUDIO_FX_DIRS; do
        [ -d "$AUDIO_FX_SRC_ROOT/$d" ] || continue
        for f in $(find "$AUDIO_FX_SRC_ROOT/$d" -maxdepth 1 \
                \( -type f -o -type l \) -name "$LIB_PATTERN" -printf '%f\n' 2>/dev/null | sort); do
            DELETE_FROM_WORK_DIR "$PARTITION" "$(_AUDIO_FX_PATH "$d" "$f")"
        done
        for f in $(find "$AUDIO_FX_SRC_ROOT/$d" -maxdepth 1 \
                \( -type f -o -type l \) -name "$WRAPPER_PATTERN" -printf '%f\n' 2>/dev/null | sort); do
            DELETE_FROM_WORK_DIR "$PARTITION" "$(_AUDIO_FX_PATH "$d" "$f")"
        done
    done

    for path in $TARGET_LIBS; do
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE_PATH" "$PARTITION" "$path" 0 0 644 "u:object_r:system_lib_file:s0"
    done
    for path in $TARGET_WRAPPERS; do
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE_PATH" "$PARTITION" "$path" 0 0 644 "u:object_r:system_lib_file:s0"
    done
    LOG "- Matched target $PARTITION $LIB_PATTERN / $WRAPPER_PATTERN"
}

COPY_TARGET_AUDIO_LIB()
{
    local PARTITION="$1"
    local NAME="$2"
    local d

    _AUDIO_FX_PATHS "$PARTITION"
    if [ -z "${TARGET_FIRMWARE_PATH:-}" ] || [ ! -d "$AUDIO_FX_TGT_ROOT" ]; then
        return 0
    fi
    for d in $AUDIO_FX_DIRS; do
        if [ -f "$AUDIO_FX_TGT_ROOT/$d/$NAME" ] || \
                [ -L "$AUDIO_FX_TGT_ROOT/$d/$NAME" ]; then
            ADD_TO_WORK_DIR "$TARGET_FIRMWARE_PATH" "$PARTITION" \
                "$(_AUDIO_FX_PATH "$d" "$NAME")" 0 0 644 "u:object_r:system_lib_file:s0"
        fi
    done
}

MATCH_TARGET_AUDIO_FX()
{
    local PARTITION="$1"
    MATCH_TARGET_AUDIO_FX_LIB "$PARTITION" "libaudiosaplus_sec*.so" "lib_SoundAlive_play_plus_ver*.so"
    MATCH_TARGET_AUDIO_FX_LIB "$PARTITION" "libsamsungSoundbooster_plus*.so" "lib_SoundBooster_ver*.so"
    COPY_TARGET_AUDIO_LIB "$PARTITION" "libmysound_legacy.so"
}

REMOVE_SPATIALIZER_BLOCKS()
{
    local FILE="$1"
    local TMP="$FILE.audio_fx.$$"
    awk '
        /^[[:space:]]*(spatializer|dlb_spatializer)[[:space:]]*\{/ {
            depth = 0
            skip = 1
        }
        skip {
            depth += gsub(/\{/, "{")
            depth -= gsub(/\}/, "}")
            if (depth <= 0) skip = 0
            next
        }
        { print }
    ' "$FILE" > "$TMP" && mv "$TMP" "$FILE"
}

REMOVE_DONOR_SPATIALIZER_IF_TARGET_LACKS()
{
    local WORK_COMMON TARGET_COMMON

    if [ -z "${TARGET_FIRMWARE_PATH:-}" ]; then
        return 0
    fi

    if [ ! -f "$TARGET_FIRMWARE_PATH/vendor/etc/audio_effects_spatializer.xml" ] && \
            [ -f "$WORK_DIR/vendor/etc/audio_effects_spatializer.xml" ]; then
        DELETE_FROM_WORK_DIR "vendor" "etc/audio_effects_spatializer.xml"
        LOG "- Removed donor spatializer effect (target stock has none)"
    fi

    WORK_COMMON="$WORK_DIR/system/system/etc/audio_effects_common.conf"
    TARGET_COMMON="$TARGET_FIRMWARE_PATH/system/system/etc/audio_effects_common.conf"
    if [ ! -f "$WORK_COMMON" ]; then
        return 0
    fi
    if [ -f "$TARGET_COMMON" ] && \
            grep -qE '^[[:space:]]*(spatializer|dlb_spatializer)[[:space:]]*\{' "$TARGET_COMMON"; then
        return 0
    fi
    if grep -qE '^[[:space:]]*(spatializer|dlb_spatializer)[[:space:]]*\{' "$WORK_COMMON"; then
        REMOVE_SPATIALIZER_BLOCKS "$WORK_COMMON"
        LOG "- Removed donor spatializer blocks from audio_effects_common.conf"
    fi
}
