# Neutralise the A17 `requireMapper4()` guard in the built system's libui.so so
# the Gralloc3/Gralloc2 fallback is reachable on a vendor that only serves HIDL
# mapper@2.0 (d2xks). Without this the framework never loads a mapper and
# SurfaceFlinger dies with LOG_ALWAYS_FATAL("gralloc-mapper is missing").
#
# The guard is inlined at THREE sites, not two. YuROM's own patcher
# (scripts/prepare_oneui9_s10_candidate.py, `legacy_mapper_patch`) rewrites all
# three and its test calls the middle one "the inlined GraphicBuffer path used by
# the real SurfaceFlinger crash" — so patching only the mapper ctor and
# preloadHal leaves the site SurfaceFlinger hits first on the fatal path.
#   GraphicBufferMapper::ctor     cmp w0,#0x23 ; b.gt -> nop
#   GraphicBuffer::ctor           cmp w0,#0x23 ; b.gt -> nop   (SurfaceFlinger)
#   GraphicBufferMapper::preloadHal cmp w0,#0x23 ; b.gt -> nop
# See docs/experiments/yurom-oneui9-note10/GRAPHICS_YUROM_VS_D2XKS.md.
#
# The three sites are located by symbol and instruction shape, not by literal
# bytes. The old table pinned each site's branch displacement (ac030054,
# ac050054, 6c000054), which encodes the distance to the fatal block and moves
# whenever the donor relinks; One UI 9.5 already moved two of the three. The
# table also shared one replacement pattern between sites 1 and 2, so after site
# 1 was patched the "already applied" probe matched site 1's own handiwork and
# site 2 was reported done while its guard stayed live. Both faults are gone now
# that scripts/internal/patch_libui_mapper_guard.py owns the edit.
#
# The 32-bit lib/libui.so needs no patch: it carries no guard at all.
#
# A17 ships TWO swcodec APEXes, both with their own libui.so, and a software
# decode can land in either one:
#   /apex/com.android.media.swcodec               (Google, from
#       system/apex/com.google.android.media.swcodec_compressed.apex)
#   /apex/com.samsung.android.media.swcodec.system (Samsung, from
#       system/apex/com.samsung.android.media.swcodec.system.signed.apex)
# There is NO com.android.media.swcodec.apex file on A17 -- the mount point
# name and the file name differ. Software video decode (C2SoftAvcDec) builds
# its first GraphicBuffer through one of these copies, not the system one. They
# are the *same* binary as the system libui.so (identical BuildId), so they
# carry the same three guards, and patching only system/lib64/libui.so leaves
# every software decode on the fatal path. That is the tombstone this fixes:
# the swcodec process (thread `oid.avc.decoder`) SIGABRTs with
# 'gralloc-mapper is missing' the moment a player reaches a frame it has to
# decode in software, which a user sees as the video stuttering at the end and
# then "unexpected runtime error". The APEXes are signed, so they cannot be
# edited in place; instead each APEX's whole /lib64 is reproduced with the
# patched libui.so and bound over the APEX's own directory from init.rc, after
# apexd has activated the APEX and before zygote.
#
# The bind is a *directory* bind, deliberately. A single-file bind over an APEX
# is refused with EACCES on this kernel -- the d2xks android16_compat layer,
# which is device-confirmed, records `mount ... netd.o ... bind` failing while
# the `/bin` directory bind succeeds -- and the SELinux rule it would need lands
# in `plat_sepolicy.cil`, which init ignores because `vendor/etc/selinux` ships
# a `precompiled_sepolicy` covering neither it nor `vendor_sepolicy.cil` (see
# the boot-sound note in AGENTS.md). A directory bind needs no rule at all: init
# already holds `mounton` on `system_file` dirs, and an APEX's /lib64 is
# `system_file` (AOSP apex/com.android.media.swcodec-file_contexts: `(/.*)?` ->
# system_file, `/lib(64)?(/.*)` -> system_lib_file, so only the *contents* are
# system_lib_file). Reproducing the whole directory also keeps the decoder's
# other libraries (libcodec2_*, libstagefright_soft_*, ...) in place.
#
# Each pattern is the guard and the instruction after it: `cmp w0,#0x23`,
# `b.gt <fatal>`, then the next instruction (kept verbatim, it differs per site).
# Unique in the donor library. On a source that has the guard (A17), a pattern
# that no longer matches is a hard failure rather than a silent no-op, so a
# rebuild that moves the offsets cannot ship an unpatched image.

LIBUI="$WORK_DIR/system/system/lib64/libui.so"

if [ ! -f "$LIBUI" ]; then
    LOGW "\033[0;33m! libui.so not found, skipping legacy mapper patch\033[0m"
    return 0
fi

GRAPHICS_LIBUI_PATCHER="$SRC_DIR/scripts/internal/patch_libui_mapper_guard.py"

# Deliver the patched system libui.so over each swcodec APEX's own copy. The
# APEX is signed, so its libui.so cannot be edited in place; the APEX is only
# mounted by apexd at runtime, so the bind runs from `on zygote-start` (after
# `perform_apex_config`, before zygote). A *file* bind is refused with EACCES on
# this kernel (see the header), so the APEX's whole /lib64 is reproduced under
# /system with the patched libui.so and the *directory* is bound over the APEX's.
# Called on every path that leaves a patched libui.so in place, including the
# already-patched rebuild, so the overlay cannot be lost.
#
# The two APEXes ship in different wrappers: Google's is a compressed APEX
# (ZIP-in-ZIP, `original_apex`), Samsung's a plain signed APEX
# (`apex_payload.img` directly). The overlay detects which by listing the outer
# ZIP, so it never assumes a shape.
#
# The APEX is read from WORK_DIR: it ships under system/apex and is required, so
# a missing one is a wrong path and aborts the build rather than shipping a
# device that still aborts on the first software-decoded frame. debugfs reads the
# payload without root, exactly like the d2xks android16_compat layer.
GRAPHICS_LIBUI_SWCODEC_APEXES=(
    "com.google.android.media.swcodec_compressed.apex /apex/com.android.media.swcodec google"
    "com.samsung.android.media.swcodec.system.signed.apex /apex/com.samsung.android.media.swcodec.system samsung"
)

GRAPHICS_LIBUI_OVERLAY_SWCODEC()
{
    GRAPHICS_LIBUI_INIT_RC="$WORK_DIR/system/system/etc/init/hw/init.rc"
    if [ ! -f "$GRAPHICS_LIBUI_INIT_RC" ]; then
        ABORT "init.rc not found; cannot overlay the swcodec APEX libui.so"
        return 1
    fi
    if ! grep -q '^on zygote-start$' "$GRAPHICS_LIBUI_INIT_RC"; then
        ABORT "init.rc has no 'on zygote-start' action to hang the swcodec overlay on"
        return 1
    fi
    if ! command -v debugfs > /dev/null; then
        ABORT "debugfs is required to extract the swcodec APEX libui.so"
        return 1
    fi
    if ! command -v unzip > /dev/null; then
        ABORT "unzip is required to extract the swcodec APEX libui.so"
        return 1
    fi

    LOG_STEP_IN "- Overlaying the swcodec APEX libui.so with the patched copy"
    mkdir -p "$TMP_DIR"
    GRAPHICS_LIBUI_SWCODEC_BINDS=""
    while read -r GRAPHICS_LIBUI_SWCODEC_APEX GRAPHICS_LIBUI_SWCODEC_DIR \
            GRAPHICS_LIBUI_SWCODEC_TAG; do
        [ -n "$GRAPHICS_LIBUI_SWCODEC_APEX" ] || continue
        GRAPHICS_LIBUI_APEX_FILE="$WORK_DIR/system/system/apex/$GRAPHICS_LIBUI_SWCODEC_APEX"
        if [ ! -f "$GRAPHICS_LIBUI_APEX_FILE" ]; then
            ABORT "swcodec APEX is missing: system/apex/$GRAPHICS_LIBUI_SWCODEC_APEX"
            return 1
        fi
        # Reproduce the APEX's whole /lib64. rdump writes <dest>/lib64/... with
        # the payload's own modes, so the decoder's other libraries come along
        # byte-identical and only libui.so is patched.
        GRAPHICS_LIBUI_COMPAT_DIR="$WORK_DIR/system/system/etc/swcodec_compat/$GRAPHICS_LIBUI_SWCODEC_TAG"
        rm -rf "$GRAPHICS_LIBUI_COMPAT_DIR"
        mkdir -p "$GRAPHICS_LIBUI_COMPAT_DIR"
        GRAPHICS_LIBUI_TMP_ROOT="$(mktemp -d "$TMP_DIR/swcodec-compat.XXXXXX")"
        # A *_compressed.apex wraps a whole APEX as `original_apex`, which in turn
        # holds `apex_payload.img`; a plain or *.signed.apex carries
        # `apex_payload.img` directly. Google's swcodec ships compressed, Samsung's
        # signed, so both shapes occur here.
        if unzip -Z1 "$GRAPHICS_LIBUI_APEX_FILE" 2> /dev/null | grep -qx original_apex; then
            EVAL "unzip -j \"$GRAPHICS_LIBUI_APEX_FILE\" original_apex -d \"$GRAPHICS_LIBUI_TMP_ROOT\"" || return 1
            GRAPHICS_LIBUI_APEX_INNER="$GRAPHICS_LIBUI_TMP_ROOT/original_apex"
        else
            GRAPHICS_LIBUI_APEX_INNER="$GRAPHICS_LIBUI_APEX_FILE"
        fi
        EVAL "unzip -j \"$GRAPHICS_LIBUI_APEX_INNER\" apex_payload.img -d \"$GRAPHICS_LIBUI_TMP_ROOT\"" || return 1
        EVAL "debugfs -R \"rdump /lib64 $GRAPHICS_LIBUI_COMPAT_DIR\" \"$GRAPHICS_LIBUI_TMP_ROOT/apex_payload.img\"" || return 1
        rm -rf "$GRAPHICS_LIBUI_TMP_ROOT"
        if [ ! -f "$GRAPHICS_LIBUI_COMPAT_DIR/lib64/libui.so" ]; then
            # Not every swcodec APEX ships its own libui.so. Google's does and its
            # mediaswcodec is the one the tombstone names; Samsung's sibling has a
            # /lib64 without libui.so, so its process resolves the (already
            # patched) system copy and needs no overlay. Skipping is correct here,
            # but record what the APEX does carry so a wrong path is visible.
            LOG "\033[0;33m! $GRAPHICS_LIBUI_SWCODEC_APEX has no lib64/libui.so; skipping (its process uses the patched system copy)\033[0m"
            LOG "\033[0;33m  lib64 holds: $(ls -1 "$GRAPHICS_LIBUI_COMPAT_DIR/lib64" 2> /dev/null | tr '\n' ' ')\033[0m"
            rm -rf "$GRAPHICS_LIBUI_COMPAT_DIR"
            continue
        fi
        # libui.so is the same binary as the patched system copy (identical
        # BuildId), so deliver the system file and keep the rest of the APEX's
        # own libraries.
        cp -f "$LIBUI" "$GRAPHICS_LIBUI_COMPAT_DIR/lib64/libui.so"
        # The directories are system_file and their contents system_lib_file,
        # matching the APEX's own file_contexts, so mediaswcodec resolves the
        # bound /lib64 exactly as it would the APEX's.
        SET_METADATA "system" "system/etc/swcodec_compat" 0 0 755 "u:object_r:system_file:s0"
        SET_METADATA "system" "system/etc/swcodec_compat/$GRAPHICS_LIBUI_SWCODEC_TAG" 0 0 755 "u:object_r:system_file:s0"
        SET_METADATA "system" "system/etc/swcodec_compat/$GRAPHICS_LIBUI_SWCODEC_TAG/lib64" 0 0 755 "u:object_r:system_file:s0"
        for GRAPHICS_LIBUI_COMPAT_LIB in "$GRAPHICS_LIBUI_COMPAT_DIR"/lib64/*; do
            SET_METADATA "system" \
                "system/etc/swcodec_compat/$GRAPHICS_LIBUI_SWCODEC_TAG/lib64/$(basename "$GRAPHICS_LIBUI_COMPAT_LIB")" \
                0 0 644 "u:object_r:system_lib_file:s0"
        done
        GRAPHICS_LIBUI_MOUNT="mount none /system/etc/swcodec_compat/$GRAPHICS_LIBUI_SWCODEC_TAG/lib64 $GRAPHICS_LIBUI_SWCODEC_DIR/lib64 bind"
        if ! grep -qF "$GRAPHICS_LIBUI_MOUNT" "$GRAPHICS_LIBUI_INIT_RC"; then
            # The sed append below prefixes the first line, so only later lines
            # carry their own indent. Each is joined by a `\`-escaped newline so
            # sed's `a\` emits them as separate action lines.
            if [ -n "$GRAPHICS_LIBUI_SWCODEC_BINDS" ]; then
                GRAPHICS_LIBUI_SWCODEC_BINDS="$GRAPHICS_LIBUI_SWCODEC_BINDS\\
    $GRAPHICS_LIBUI_MOUNT"
            else
                GRAPHICS_LIBUI_SWCODEC_BINDS="$GRAPHICS_LIBUI_MOUNT"
            fi
        fi
    done <<EOF
$(printf '%s\n' "${GRAPHICS_LIBUI_SWCODEC_APEXES[@]}")
EOF
    if [ -n "$GRAPHICS_LIBUI_SWCODEC_BINDS" ]; then
        sed -i "/^on zygote-start$/a\\
    # media.swcodec loads libui.so from its own APEX; bind a reproduced /lib64\\
    # with the patched copy over it so a software video decode does not abort\\
    # with \"gralloc-mapper is missing\". A file bind is refused with EACCES.\\
    # A directory bind needs no SELinux rule: init has mounton on system_file.\\
    $GRAPHICS_LIBUI_SWCODEC_BINDS" \
            "$GRAPHICS_LIBUI_INIT_RC"
    fi
    unset GRAPHICS_LIBUI_SWCODEC_APEX GRAPHICS_LIBUI_SWCODEC_DIR GRAPHICS_LIBUI_SWCODEC_TAG \
        GRAPHICS_LIBUI_APEX_FILE GRAPHICS_LIBUI_APEX_INNER GRAPHICS_LIBUI_COMPAT_DIR \
        GRAPHICS_LIBUI_COMPAT_LIB GRAPHICS_LIBUI_TMP_ROOT GRAPHICS_LIBUI_SWCODEC_BINDS \
        GRAPHICS_LIBUI_MOUNT
    LOG_STEP_OUT
    return 0
}

LOG_STEP_IN "- Enabling the legacy gralloc mapper fallback in libui.so"

# The patcher distinguishes "no guard on this source" (exit 3: a pre-A17 libui,
# nothing to do) from "guard expected but not found" (exit 2: a drifted build
# that must abort) from "guard still live" (--check exit 1). Older sources
# (A16 / API 36 and below) predate requireMapper4() and carry no guard at all.
GRAPHICS_LIBUI_STATUS=0
python3 "$GRAPHICS_LIBUI_PATCHER" --check "$LIBUI" || GRAPHICS_LIBUI_STATUS=$?

case "$GRAPHICS_LIBUI_STATUS" in
    0)
        LOGW "\033[0;33m! libui.so guard already neutralised, nothing to do\033[0m"
        LOG_STEP_OUT
        GRAPHICS_LIBUI_OVERLAY_SWCODEC || return 1
        return 0
        ;;
    1)
        # Guard present and live: neutralise it. A partial result is worse than
        # an unpatched image, so the patcher writes all sites or none.
        python3 "$GRAPHICS_LIBUI_PATCHER" "$LIBUI" || {
            ABORT "legacy mapper patch failed; could not neutralise every guard site"
            return 1
        }
        ;;
    3)
        if [[ "${SOURCE_API_LEVEL:-0}" -ge 36 ]]; then
            ABORT "the A17 libui.so carries no requireMapper4() guard in any known site"
            return 1
        fi
        LOG "\033[0;33m! Source API ${SOURCE_API_LEVEL:-unknown} predates the requireMapper4() guard; nothing to do\033[0m"
        LOG_STEP_OUT
        return 0
        ;;
    4)
        # Some functions carry a guard and some do not. Patching the rest would
        # leave one caller on the fatal path while reporting success. The
        # patcher has already named the function and said whether its symbol is
        # missing or its guard changed shape.
        ABORT "the A17 libui.so guards only some requireMapper4() sites; refusing to half-patch. If this is a new donor, run scripts/internal/pull_gralloc_mapper_libs.sh on a device running it and check the real layout before changing the matcher."
        return 1
        ;;
    *)
        ABORT "legacy mapper patch could not inspect libui.so"
        return 1
        ;;
esac

LOG_STEP_OUT

GRAPHICS_LIBUI_OVERLAY_SWCODEC || return 1

unset LIBUI GRAPHICS_LIBUI_PATCHER GRAPHICS_LIBUI_STATUS
