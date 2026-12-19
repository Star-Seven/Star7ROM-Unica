# vendor.prop names the S25 Ultra ACH_* alerts, which the source SoundTheme set
# does not ship; import the plain-named set so default alerts keep resolving.
# Previously shipped inside the now-disabled paradigm mod.
# Additive on purpose: the source set stays selectable, and ui/ is deliberately
# NOT touched so bootsound's PowerOn.ogg and the source PowerOff/shutdown sounds
# survive (pa3qxxx ui/ ships neither).
ADD_TO_WORK_DIR "pa3qxxx" "system" "system/media/audio/ringtones"
ADD_TO_WORK_DIR "pa3qxxx" "system" "system/media/audio/notifications"
