# Boot sound ships as data only (Ogg, silent placeholder, init gate, system.prop
# switch); no sepolicy edit. An earlier allow rule for samsungpowersoundplay was
# never device-verified, and forcing a policy recompile delays init past the play
# window, so it stays out. If the sound is ever genuinely silent, prove it with
# device evidence before touching sepolicy again.

# Older builds wrote persist.sys.unica.bootsound=true into system/build.prop.
# Remove that stale default so the init trigger seeds false only when the user
# has never changed the Settings toggle (official firmware is silent by default).
SET_PROP "system" "persist.sys.unica.bootsound" --delete

# The toggle's OFF state is the image default: PowerOn.ogg in the module's
# system/ tree is a silent placeholder, so a boot with the toggle off needs no
# runtime mount at all. For the ON state the init gate bind-mounts a
# build-staged copy of the whole audio/ui/ directory with the real sound
# restored -- single-file binds are refused with EACCES on this kernel, so the
# swap has to be at directory granularity. Stage the overlay from what the
# staged work_dir holds so every stock ui/ sound survives under the bind.
LOG "- Staging the boot-sound ON overlay (directory bind)"
GATE_STAGE="$SRC_DIR/.bootsound_star7_gate"
UI_STAGED="$WORK_DIR/system/system/media/audio/ui"
if [ -d "$UI_STAGED" ]; then
    rm -rf "$GATE_STAGE"
    mkdir -p "$GATE_STAGE/system/system/media/audio"
    cp -a "$UI_STAGED" "$GATE_STAGE/system/system/media/audio/star7_gate_on"
    if [ -f "$UI_STAGED/PowerOn.ogg.loud" ]; then
        cp -f "$UI_STAGED/PowerOn.ogg.loud" \
            "$GATE_STAGE/system/system/media/audio/star7_gate_on/PowerOn.ogg"
    fi
    ADD_TO_WORK_DIR "$GATE_STAGE" "system" "system/media/audio/star7_gate_on" \
        0 0 755 "u:object_r:system_file:s0"
    rm -rf "$GATE_STAGE"
else
    LOGW "audio/ui not staged; bootsound ON overlay skipped"
fi
