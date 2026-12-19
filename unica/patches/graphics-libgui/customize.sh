# Fix two BufferQueue paths in libgui.so:
#
# 1. Neutralise the generation check so a codec can re-attach its output buffers
#    after a surface switch.
# 2. Make the H2B HIDL adapter skip QueueBufferInput::isDroppable before the
#    fence, so screen recording can queue frames into a HIDL codec input
#    surface.
#
# Leaving a video in MT管理器 (and any app that plays into a SurfaceView) shows
# "unexpected runtime error" and freezes the UI for ~2 s. The device log is
# deterministic (3 of 3 play sessions):
#
#   MediaCodec: [OMX.Exynos.avc.dec] setting surface generation to 22381582
#   BufferQueueProducer: attachBuffer: generation number mismatch [buffer 0] [queue 22381582]
#   Surface : attachBuffer: IGraphicBufferProducer call failed (-22)
#   ACodec  : failed to attach buffer 0x... to the new surface: Invalid argument (22)
#
# The back press tears the SurfaceView's surface down and recreates it.
# MediaCodec re-connects to the new surface, MediaCodec::connectToSurface bumps
# the surface generation (a deliberate "HACK: clear any free buffers" scheme),
# and ACodec::handleSetSurface re-attaches the codec's existing output buffers
# with Surface::attachBuffer. BufferQueueProducer::attachBuffer then sees the
# buffer's generation (old) differ from the queue's (new) and returns BAD_VALUE,
# which ACodec turns into the error the app reports.
#
# The check exists to stop a producer attaching a buffer that a *different*
# generation of the queue handed out. ACodec's re-attach is not that case: it
# re-attaches buffers this producer already owns, during a surface switch.
# dequeueBuffer re-stamps the generation on every fresh buffer, so tolerating a
# stale generation on the re-attach path does not weaken the guarantee.
#
# AOSP is unchanged in this area (frameworks/av, frameworks/native; android-16,
# -17 and main all behave the same), so this is not a Samsung regression to wait
# out: the fix is a one-instruction patch that replaces the `b.ne` to the
# mismatch error block with a NOP.
#
# The site is located by symbol and string, never by a hardcoded offset, so a
# rebuild that moves the layout is still patched and a source that no longer has
# the shape fails the build instead of shipping an unpatched image.
#
# The second fix is for the virtual-display screen-record path. SurfaceFlinger
# renders ScreenRecorder into the codec's HIDL input surface, so it queues
# through H2BGraphicBufferProducer. A17 added `isDroppable` (and an optional
# picture-profile field) before the fence in QueueBufferInput, but H2B's
# hand-written unflatten still reads the old layout. It treats isDroppable as
# the first byte of the fence, wrapAs() fails, and queueBuffer returns
# BAD_VALUE:
#
#   E H2BGraphicBufferProducer: queueBuffer - Invalid input
#   E Surface : [LegacyVirtualDisplaySurface](id:0) queueBuffer: error -22
#   E SurfaceFlinger: Error when queueing buffer for display [ScreenRecorder]: -22
#
# The donor's QueueBufferInput::flatten writes isDroppable and slot as two
# consecutive bytes before the fence, and no picture-profile fields. The
# unflatten helper reads isDroppable, advances one byte, then reads the fence;
# advancing two bytes skips slot as well. The helper has no symbol, so it is
# found through the exported queueBuffer symbol's call graph.
#
# Only the source-native libgui.so is patched. On a source older than API 36 the
# product_feature module replaces libgui.so with an e1sxxx/e2sxxx prebuilt (and
# would overwrite this patch, since that module runs later in `sort` order); that
# path is gated off for an API 36+ source, so this module refuses to run there
# rather than leave a half-applied image.

LIBGUI="$WORK_DIR/system/system/lib64/libgui.so"
LIBGUI_PATCHER="$SRC_DIR/scripts/internal/patch_libgui_attach_generation.py"
LIBGUI_H2B_PATCHER="$SRC_DIR/scripts/internal/patch_libgui_h2b_queuebuffer.py"

if [ ! -f "$LIBGUI" ]; then
    LOGW "\033[0;33m! libgui.so not found, skipping BufferQueue patches\033[0m"
    return 0
fi

if [ ! -f "$LIBGUI_PATCHER" ] || [ ! -f "$LIBGUI_H2B_PATCHER" ]; then
    ABORT "libgui patchers not found under scripts/internal/"
    return 1
fi

if [[ "${SOURCE_API_LEVEL:-0}" -lt 36 ]]; then
    LOGW "\033[0;33m! Source API ${SOURCE_API_LEVEL:-unknown} replaces libgui.so with a prebuilt; skipping the BufferQueue patches\033[0m"
    return 0
fi

LOG_STEP_IN "- Patching the BufferQueue generation check in libgui.so"

# `--check` reports the site without writing. A miss on an API 36+ source means
# the shape moved and the build must stop, exactly like the libui guard.
if ! LIBGUI_CHECK="$(python3 "$LIBGUI_PATCHER" --check "$LIBGUI" 2>&1)"; then
    printf '%s\n' "$LIBGUI_CHECK" >&2
    ABORT "the A17 libgui.so no longer matches the pinned BufferQueue generation check"
    return 1
fi
printf '%s\n' "$LIBGUI_CHECK"

if ! LIBGUI_APPLY="$(python3 "$LIBGUI_PATCHER" --apply "$LIBGUI" 2>&1)"; then
    printf '%s\n' "$LIBGUI_APPLY" >&2
    ABORT "failed to patch the BufferQueue generation check in libgui.so"
    return 1
fi
printf '%s\n' "$LIBGUI_APPLY"

# Re-read through the patcher: it now reports the branch gone, which confirms
# the NOP landed where the check was rather than somewhere else.
if ! LIBGUI_VERIFY="$(python3 "$LIBGUI_PATCHER" --check "$LIBGUI" 2>&1)"; then
    printf '%s\n' "$LIBGUI_VERIFY" >&2
    ABORT "libgui.so patch did not take effect"
    return 1
fi
if ! grep -q "already patched" <<< "$LIBGUI_VERIFY"; then
    printf '%s\n' "$LIBGUI_VERIFY" >&2
    ABORT "libgui.so generation check is still present after patching"
    return 1
fi

LOG "- NOPed the BufferQueueProducer::attachBuffer generation check"
LOG_STEP_OUT

LOG_STEP_IN "- Patching the H2B QueueBufferInput unflatten in libgui.so"

if ! LIBGUI_H2B_CHECK="$(python3 "$LIBGUI_H2B_PATCHER" --check "$LIBGUI" 2>&1)"; then
    printf '%s\n' "$LIBGUI_H2B_CHECK" >&2
    ABORT "the A17 libgui.so no longer matches the pinned H2B QueueBufferInput layout"
    return 1
fi
printf '%s\n' "$LIBGUI_H2B_CHECK"

if ! LIBGUI_H2B_APPLY="$(python3 "$LIBGUI_H2B_PATCHER" --apply "$LIBGUI" 2>&1)"; then
    printf '%s\n' "$LIBGUI_H2B_APPLY" >&2
    ABORT "failed to patch the H2B QueueBufferInput unflatten in libgui.so"
    return 1
fi
printf '%s\n' "$LIBGUI_H2B_APPLY"

if ! LIBGUI_H2B_VERIFY="$(python3 "$LIBGUI_H2B_PATCHER" --check "$LIBGUI" 2>&1)"; then
    printf '%s\n' "$LIBGUI_H2B_VERIFY" >&2
    ABORT "libgui.so H2B patch did not take effect"
    return 1
fi
if ! grep -q "already patched" <<< "$LIBGUI_H2B_VERIFY"; then
    printf '%s\n' "$LIBGUI_H2B_VERIFY" >&2
    ABORT "libgui.so H2B unflatten is still unpatched"
    return 1
fi

LOG "- Made the H2B adapter skip QueueBufferInput::isDroppable before the fence"
LOG_STEP_OUT

unset LIBGUI LIBGUI_PATCHER LIBGUI_H2B_PATCHER \
    LIBGUI_CHECK LIBGUI_APPLY LIBGUI_VERIFY \
    LIBGUI_H2B_CHECK LIBGUI_H2B_APPLY LIBGUI_H2B_VERIFY
