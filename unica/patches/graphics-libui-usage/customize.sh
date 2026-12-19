# Allow the legacy gralloc EXTERNAL_DISP usage bit (0x2000) through libui.
#
# A17's Gralloc2/3 mapper validates the usage mask against the HIDL
# mapper@2.0/2.1 BufferUsage enum. The Exynos 9825 vendor gralloc still asks for
# GRALLOC_USAGE_EXTERNAL_DISP (0x2000), which that enum does not declare, so the
# validator returns BAD_VALUE before the vendor allocator is reached:
#
#   E/Gralloc2: buffer descriptor contains invalid usage bits 0x2000
#   E/GraphicBufferAllocator: Failed to allocate (1440 x 3120) ... usage 402900: -22
#   E/ACodec: dequeueBuffer failed: BAD_VALUE(-22)
#
# That is the black InfinityWallpaper (video output buffers never allocate).
# The vendor gralloc accepts 0x2000;
# only libui's pre-flight check rejects it. Patch the validation branch to let
# the vendor decide. The later GPU_DATA_BUFFER/non-BLOB check is untouched.
#
# The patcher locates Gralloc2Mapper/3Mapper::validateBufferDescriptorInfo by
# exported symbol and the exact ands/b.eq instruction pair, so a donor rebuild
# that moves the site fails the build instead of shipping an unpatched image.

if [ "${SOURCE_BUILD_API:-}" != "37" ]; then
    LOG "- Legacy gralloc usage bits are only needed on One UI 9.5 (API 37); skipping"
    return 0
fi

LIBUI_PATCHER="$SRC_DIR/scripts/internal/patch_libui_gralloc_usage.py"
LIBUI_FILES=()

if [ -f "$WORK_DIR/system/system/lib64/libui.so" ]; then
    LIBUI_FILES+=("$WORK_DIR/system/system/lib64/libui.so")
fi

# graphics-libui copies the patched system libui into these swcodec overlays;
# patch the copies too when that module is present.
for LIBUI_COPY in "$WORK_DIR"/system/system/etc/swcodec_compat/*/lib64/libui.so; do
    [ -f "$LIBUI_COPY" ] && LIBUI_FILES+=("$LIBUI_COPY")
done

if [ ${#LIBUI_FILES[@]} -eq 0 ]; then
    LOGW "\033[0;33m! libui.so not found, skipping legacy gralloc usage patch\033[0m"
    return 0
fi

if [ ! -f "$LIBUI_PATCHER" ]; then
    ABORT "libui gralloc usage patcher not found: scripts/internal/patch_libui_gralloc_usage.py"
    return 1
fi

LOG_STEP_IN "- Allowing legacy gralloc 0x2000 usage bits in libui.so"

for LIBUI in "${LIBUI_FILES[@]}"; do
    if ! LIBUI_APPLY="$(python3 "$LIBUI_PATCHER" "$LIBUI" 2>&1)"; then
        printf '%s\n' "$LIBUI_APPLY" >&2
        ABORT "failed to patch legacy gralloc usage validation in $LIBUI"
        return 1
    fi
    printf '%s\n' "$LIBUI_APPLY"
    if ! LIBUI_VERIFY="$(python3 "$LIBUI_PATCHER" --check "$LIBUI" 2>&1)"; then
        printf '%s\n' "$LIBUI_VERIFY" >&2
        ABORT "legacy gralloc usage validation is still live in $LIBUI"
        return 1
    fi
done

LOG_STEP_OUT

unset LIBUI LIBUI_FILES LIBUI_COPY LIBUI_PATCHER LIBUI_APPLY LIBUI_VERIFY
