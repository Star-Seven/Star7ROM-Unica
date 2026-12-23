# No sepolicy edit. The boot sound ships as data only (the Ogg, a silent
# placeholder, the init gate and the system.prop switch); apply_modules.sh
# copies the module's system/ tree, and that is all this mod needs.
#
# Earlier revisions appended
#   (allow samsungpowersoundplay audio_service (service_manager (find)))
# to system_ext_sepolicy.cil, on the theory that AudioSystem::get_audio_policy_service()
# looks the policy up under the service name "audio" (labeled audio_service) and
# the find was denied, so getSettingVolume() resolved to 0 and the track played
# silently. That theory was never device-verified and is empirically wrong: a
# device flash WITHOUT the rule boots normally and plays the boot sound.
#
# The rule is actively harmful. Editing system_ext_sepolicy.cil invalidates
# precompiled_sepolicy (it is covered by
# precompiled_sepolicy.system_ext_sepolicy_and_mapping.sha256), so init is forced
# to recompile the policy at boot. That recompile delays the boot past the
# samsungpowersoundplay window (its main only plays while dev.bootcomplete=0), so
# the sound is missed, and it shows up on the device as the first screen
# restarting twice before the boot proceeds. Do not re-add this rule.
#
# If the boot sound is ever genuinely silent, prove it with the device evidence
# listed in AGENTS.md ("Custom boot sound") before touching sepolicy again: a
# post-boot `setprop service.media.powersnd 1` is NOT a valid test, because main
# rejects it once dev.bootcomplete is 1.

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
