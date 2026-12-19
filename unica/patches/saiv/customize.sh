# Port the donor (S948B) on-device AI model data that the exynos9825 target
# vendor lacks. The Gallery / Photo Editor AI load their models from
# /vendor/etc/petdetector and /vendor/{etc/,}saiv/...; the target vendor has
# none of them, so the AI libraries throw and the apps abort the moment an AI
# feature runs. The reported crash is the Photo Editor's pet detection:
#
#   libPetDetector_v1.camera.samsung.so  std::out_of_range (basic_string)
#   VIZ_PET_DETECTOR_MULTIF: Models path :/vendor/etc/petdetector/
#   LvmUtility_GetPetFaceBodyCropPair -> exec_with_thresholding -> abort
#
# Mirrors UN1CA unica/patches/saiv/customize.sh and the Pet Detector block of
# unica/mods/paradigm/customize.sh. Rather than guess individual model names -
# the S948B generation uses aic_pet_detector where older donors used
# pet_detector/pet_mypetsearch, and everything lives under vendor/etc/saiv (with
# "etc") - copy the whole donor AI model trees. The target vendor has no saiv at
# all, so there is nothing to conflict with. Each tree is skipped when the donor
# does not carry it.
SOURCE_FIRMWARE_PATH="${SOURCE_FIRMWARE_PATH:-$(cut -d "/" -f 1 -s <<< "$SOURCE_FIRMWARE")_$(cut -d "/" -f 2 -s <<< "$SOURCE_FIRMWARE")}"
DONOR_ROOT="$FW_DIR/$SOURCE_FIRMWARE_PATH"

ADD_DONOR_VENDOR_TREE()
{
    local REL="$1"
    if [ ! -d "$DONOR_ROOT/vendor/$REL" ]; then
        LOGW "- donor /vendor/$REL missing; skipping"
        return 0
    fi
    if [ -d "$WORK_DIR/vendor/$REL" ]; then
        DELETE_FROM_WORK_DIR "vendor" "$REL"
    fi
    LOG "- Adding donor /vendor/$REL"
    ADD_TO_WORK_DIR "$DONOR_ROOT" "vendor" "$REL"
}

LOG_STEP_IN "- Porting on-device AI models from the donor vendor"
# Photo editor PetDetector (libPetDetector_v1, LvmUtility_GetPetFaceBodyCropPair)
ADD_DONOR_VENDOR_TREE "etc/petdetector"
# All SAIV image-understanding models (aic_pet_detector, ai/hs/hr/sm_segmenter,
# unified_detector, slens_*, artifact/doc_rectifier, dvs, fm, ss_magnet, ...)
ADD_DONOR_VENDOR_TREE "etc/saiv"
# SAIV verifier models kept outside /vendor/etc (hdr_verifier, moon_verifier)
ADD_DONOR_VENDOR_TREE "saiv"
LOG_STEP_OUT

unset SOURCE_FIRMWARE_PATH DONOR_ROOT
unset -f ADD_DONOR_VENDOR_TREE
