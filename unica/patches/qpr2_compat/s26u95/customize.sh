# Android 17 assumes a GKI 5.x/6.x kernel; this device runs 4.14.356. See
# scripts/internal/patch_legacy_kernel_compat.py for what each edit does and why
# it is conditional on the original bytes.
LOG_STEP_IN "- Applying legacy kernel compatibility patches"
python3 "$SRC_DIR/scripts/internal/patch_legacy_kernel_compat.py" "$WORK_DIR" || exit 1
LOG_STEP_OUT

# cameraserver aborts when AIBinder_linkToDeath returns -ENOSYS, which this
# device's binder always does. See scripts/internal/patch_a17_cameraserver.py.
CAMERASERVER="$WORK_DIR/system/system/bin/cameraserver"
if [ -f "$CAMERASERVER" ]; then
    LOG_STEP_IN "- Making cameraserver tolerate the legacy binder"
    python3 "$SRC_DIR/scripts/internal/patch_a17_cameraserver.py" "$CAMERASERVER" || exit 1
    LOG_STEP_OUT
fi
unset CAMERASERVER

# Two QPR2 framework defects stop this donor from booting once repacked.
#
# GeneratedPolicyMetadata ships an empty sPolicies map because the annotation
# processor that fills it runs at build time. Repacked here the map stays
# empty, the first getPolicyMetadata() call from DevicePolicyManagerService
# throws, and system_server dies during boot.
#
# Build.isBuildConsistent() compares each partition's recorded fingerprint
# against the running one. Pairing a donor system with this device's vendor
# makes that comparison fail on every boot, raising the "internal problem with
# your device" dialog.
FRAMEWORK_DIR="$APKTOOL_DIR/system/framework/framework.jar"
if [ -f "$WORK_DIR/system/system/framework/framework.jar" ]; then
    LOG_STEP_IN "- Patching the QPR2 framework boot checks"
    DECODE_APK "system" "system/framework/framework.jar" || exit 1
    python3 "$SRC_DIR/scripts/internal/patch_qpr2_framework_boot.py" \
        "$FRAMEWORK_DIR" || exit 1
    LOG_STEP_OUT
fi
unset FRAMEWORK_DIR

# One UI 9.5 reports a QPR2 build number; keep the ROM identifiable in Settings.
SET_PROP "system" "ro.build.version.oneui" "90500"

# privapp-permissions failures abort boot on a strict allowlist. The donor
# allowlists its own package set, so log instead of enforcing while the port
# still differs from it.
SET_PROP "system" "ro.control_privapp_permissions" "log"
SET_PROP "vendor" "ro.control_privapp_permissions" "log"

# SystemUI starts the Bluetooth stack before it is up on this platform and
# throws SecurityException on BLUETOOTH_CONNECT. The permission only exists in
# the donor's own allowlist, so grant it here when the file is present.
SYSUI_PERM="$WORK_DIR/system_ext/etc/permissions/com.android.systemui.xml"
if [ -f "$SYSUI_PERM" ] && ! grep -q "android.permission.BLUETOOTH_CONNECT" "$SYSUI_PERM"; then
    LOG "- Granting Bluetooth permissions to SystemUI"
    sed -i '/<permission name="android.permission.BLUETOOTH_PRIVILEGED"\/>/a \
        <permission name="android.permission.BLUETOOTH_CONNECT"/>\
        <permission name="android.permission.BLUETOOTH_SCAN"/>\
        <permission name="android.permission.BLUETOOTH_ADVERTISE"/>' "$SYSUI_PERM"
fi
unset SYSUI_PERM

# ro.telephony.sim_slots.count is read by the QPR2 telephony stack, but the
# property context only exists in newer vendor trees.
PROPERTY_CONTEXTS="$WORK_DIR/system/system/etc/selinux/plat_property_contexts"
if [ -f "$PROPERTY_CONTEXTS" ] && \
        ! grep -q '^ro\.telephony\.sim_slots\.count[[:space:]]' "$PROPERTY_CONTEXTS"; then
    LOG "- Adding ro.telephony.sim_slots.count property context"
    echo "ro.telephony.sim_slots.count      u:object_r:telephony_config_prop:s0 exact int" \
        >> "$PROPERTY_CONTEXTS"
fi
unset PROPERTY_CONTEXTS
