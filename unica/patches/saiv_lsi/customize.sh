# Opt-in LSI (Exynos) AI stack overlay from a staged SM-S942B tree.
#
# The One UI 9.5 donor (S948B) is a Snapdragon build: its FM / scan models in
# /vendor/etc/saiv are Qualcomm .dlc, but the exynos9825 vendor ships the LSI
# NN stack (snap/snaplite), which reads .nnc/.tflite sets. The Exynos 2600
# (SM-S942B) firmware carries the matching LSI models; the Gallery scanner and
# object eraser fail on the donor .dlc set. This module overlays the LSI models
# when the build is pointed at a staged S942B tree:
#
#   SAIV_LSI_AI_ROOT=/path/to/staged/SM-S942B_EUX   tree with vendor/, system/
#   SAIV_LSI_RUNTIME=1                              also install the NN runtime libs
#   SAIV_LSI_RUNTIME_VENDOR=1                       ... and swap the vendor SNAP/ENN
#                                                   libs for the S26 set (default:
#                                                   keep the target vendor's own)
#   SAIV_LSI_MODELS="image_understanding/db/fm ..." override the model dir list
#
# Device evidence (d2xks, One UI 9.5): the exynos9825 *target* vendor already
# ships a working LSI snap/snaplite/enn stack and registers the SNAP HAL; the
# Gallery scanner/eraser fail because the *system*-side EDEN runtime that the
# donor libs expect (libeden_nn_on_system, libeden_rt_stub.edensdk,
# libenn_wrapper_system, public.libraries-edensdk/-snap) is absent. So by
# default only the system partition adds runtime files; swapping the vendor
# libs is opt-in because a S26 build may not run on the 9825 NPU/kernel.
#
# scripts/collect_lsi_ai_stack.sh downloads that tree from the
# s942b-saiv-collected release. Unset SAIV_LSI_AI_ROOT in a vanilla build keeps
# this module a no-op; nothing changes unless opted in.

if [ -z "${SAIV_LSI_AI_ROOT:-}" ] || [ ! -d "$SAIV_LSI_AI_ROOT/vendor" ]; then
    LOG "- SAIV_LSI_AI_ROOT unset or not staged; LSI AI stack skipped"
    return 0
fi

LOG_STEP_IN "- Overlaying LSI on-device AI stack from ${SAIV_LSI_AI_ROOT//$SRC_DIR\//}"
MODDIR="$(dirname "${BASH_SOURCE[0]}")"

# 1) model trees under /vendor/etc/saiv (default: the Foundational-Model set)
if [ -n "${SAIV_LSI_MODELS:-}" ]; then
    MODELS="$SAIV_LSI_MODELS"
else
    MODELS="$(sed -e '/^[[:space:]]*#/d' -e '/^[[:space:]]*$/d' "$MODDIR/models.manifest")"
fi
for REL in $MODELS; do
    DELETE_FROM_WORK_DIR "vendor" "etc/saiv/$REL"
    ADD_TO_WORK_DIR "$SAIV_LSI_AI_ROOT" "vendor" "etc/saiv/$REL"
done

# 1b) The 9.5 FM engine probes MULTIPLE model roots. Samsung's native libs bake
# in one root per backend (Stride OCR precedent, docs/FIXES_STAR7.md: the same
# tree lives in /system/saiv AND /vendor/saiv; a lib probing only its baked-in
# root reports "not found" when the tree only landed in the other). RR2 showed
# exactly that: the FM LSI probe came up empty although the .nnc/.info existed
# under /vendor/etc/saiv - the donor QC build keeps .dlc there, but the LSI
# (.nnc) probe looks at /vendor/saiv (the S942B donor keeps image_understanding
# under /vendor/saiv, not /etc). So mirror each model tree to /vendor/saiv and,
# with SAIV_LSI_MIRROR_SYSTEM=1, to /system/saiv too.
MIRROR_ROOTS="vendor/saiv"
[[ "${SAIV_LSI_MIRROR_SYSTEM:-0}" == "1" ]] && MIRROR_ROOTS+=" system/saiv"
for REL in $MODELS; do
    for ROOT in $MIRROR_ROOTS; do
        PART="${ROOT%/*}"
        MIRROR_TMP=""
        if [[ "$PART" == "system" ]]; then
            SRC="$SAIV_LSI_AI_ROOT/system/system/$ROOT/$REL"
        else
            SRC="$SAIV_LSI_AI_ROOT/$ROOT/$REL"
        fi
        if [ ! -d "$SRC" ]; then
            # Staged tree only carries /vendor/etc/saiv; stage a copy.
            BASE="$SAIV_LSI_AI_ROOT/vendor/etc/saiv/$REL"
            [ -d "$BASE" ] || continue
            MIRROR_TMP="$(mktemp -d "${TMP_DIR:-${TMPDIR:-/tmp}}/saiv-mirror.XXXXXX")"
            mkdir -p "$MIRROR_TMP/$ROOT/$(dirname "$REL")"
            cp -a "$BASE" "$MIRROR_TMP/$ROOT/$REL"
            SRC="$MIRROR_TMP"
        fi
        DELETE_FROM_WORK_DIR "$PART" "$ROOT/$REL"
        ADD_TO_WORK_DIR "$SRC" "$PART" "$ROOT/$REL"
        [ -n "$MIRROR_TMP" ] && rm -rf "$MIRROR_TMP"
        unset MIRROR_TMP
    done
done
unset MIRROR_ROOTS

# 2) NN runtime libs (off by default: swapping a big ABI set can regress the
# already-working OCR path)
if [[ "${SAIV_LSI_RUNTIME:-0}" == "1" ]]; then
    LOCAL="${SAIV_LSI_RUNTIME_VENDOR:-0}"
    while IFS= read -r LINE; do
        [[ "$LINE" == "#"* || -z "$LINE" ]] && continue
        PART="$(cut -d ":" -f 1 -s <<< "$LINE")"
        REL="$(cut -d ":" -f 2- -s <<< "$LINE")"
        if [ -z "$PART" ] || [ -z "$REL" ]; then
            continue
        fi
        if [[ "$PART" == "vendor" && "$LOCAL" != "1" ]]; then
            continue
        fi
        if [ -e "$SAIV_LSI_AI_ROOT/$PART/$REL" ]; then
            DELETE_FROM_WORK_DIR "$PART" "$REL"
            ADD_TO_WORK_DIR "$SAIV_LSI_AI_ROOT" "$PART" "$REL"
        else
            LOGW "- LSI runtime file missing in donor: $PART/$REL"
        fi
    done < "$MODDIR/runtime.manifest"
    if [ "$LOCAL" != "1" ]; then
        LOG "- Kept the target vendor's own SNAP/ENN runtime (system-side EDEN/snap added); set SAIV_LSI_RUNTIME_VENDOR=1 to swap the vendor libs too"
    fi
fi

unset MODDIR MODELS
LOG_STEP_OUT