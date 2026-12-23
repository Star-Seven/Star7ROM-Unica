#!/usr/bin/env bash

# Software face unlock for the Exynos9825 Note10 lineup
# (d1/d1xks/d2s/d2x/d2xks) A17 build, route A: keep the A17 UI untouched and
# make the AOSP FaceManager path connect to the device-correct engine
# (the bio.face app + faced + the NOTE10 libFaceService).
# The build input can arrive debloated of the face engine entirely, so this
# module restores the STOCK NOTE10 native stack and re-binds it facePort-style:
#   - faced_real (the ELF daemon) runs DIRECTLY via faced.rc with NO a12
#     LD_PRELOAD - the engine executes against the A17 system libs (facePort
#     config; the /system/lib64/a12 preload approach was abandoned).
#   - the NOTE10 engine libs + HAL (libFaceService/libsecfr_engine/
#     libsecfr_model/libteecl/libsavscmn/face.default.so, android.hardware.
#     biometrics.face@1.0, vendor.samsung.hardware.biometrics.face@2.0/@3.0,
#     android.hardware.biometrics.face-V4-ndk) whenever the target lacks them;
#   - facePort section 7: the engine's C++ containers are private SAME-VERSION
#     A12 copies (libutils_face.so / libstagefright_foundation_face.so, bound
#     via DT_NEEDED in the shipped libFaceService.so) so SortedVector/ALooper
#     is not corrupted by the A17 copies; libface_shim.so is the FIRST NEEDED
#     and interposes BufferQueue::createBufferQueue/BufferItem, bridging the
#     A12 engine's buffer ABI onto A17 libgui.
# and adds:
#   - services.jar: TWO smali edits. HidlToAidlSensorAdapter.getIBiometricsFace
#     drops the SemFaceServiceExImpl()==null NPE trap so the STOCK
#     BioFaceHidlAdapter fallback (already in the base, gated behind the trap)
#     can run. With the V3 seh HAL absent (a.length=0 on this device) that
#     fallback returns a real daemon that binds the bio.face app, so
#     isHardwareDetected() -> true and enroll/auth flow through the app ->
#     faced -> NOTE10 engine, all via the A17 AOSP FaceManager path.
#     SemFaceEnrollClient.startHalOperation publishes its mPreviewSurface into
#     BioFaceHidlAdapter.sEnrollPreviewSurface, so the adapter can pass the
#     caller's Surface to BioFaceService in oneui8_preview_surface (the 9.5
#     equivalent of the proven 9.0 FaceEnrollClient patch).
#   - framework.jar: the bio.face AIDL set (app-visible) + the three missing
#     IBiometricService sem* methods (local no-ops) so the app does not die
#     with AbstractMethodError on lockout queries, plus thin
#     DisplayManager.convertToBacklight / InputManager.getLidState wrappers;
#   - the BioFaceService engine app (STOCK A17 S721B apk, /system/priv-app) +
#     its privapp-permissions/sysconfig XMLs;
#   - the faced IFaceDaemon service-context mapping + selinux backfill.
# The base's ro.product.device/name/model are left alone here; section 3.5 only
# claims the system-partition device the face engine keys off.

LOG_STEP_IN "- Installing the face-unlock wiring (Exynos9825 ${TARGET_CODENAME:-unknown})"

FACE_SYSTEM="$WORK_DIR/system/system"
# Per-target native set: native/<codename>/system overrides the shared
# native/system fallback (the Note10 family set taken from N976N).
FACE_NATIVE="$MODPATH/native/${TARGET_CODENAME:-system}"
if [ ! -d "$FACE_NATIVE/system" ]; then
    FACE_NATIVE="$MODPATH/native"
fi

# --- file_context / fs_config helpers (same contract the A12 port used) ---
_FACE_LABELED()
{
    python3 - "$WORK_DIR/configs/file_context-system" "/system/$1" <<'FACE_PY'
import re, sys
path = sys.argv[2]
for line in open(sys.argv[1], encoding="utf-8", errors="replace"):
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    pattern = line.split(None, 1)[0]
    try:
        if re.match("^" + pattern + "$", path):
            sys.exit(0)
    except re.error:
        continue
sys.exit(1)
FACE_PY
}

_FACE_FORCE_LABEL()
{
    python3 - "$WORK_DIR/configs/file_context-system" "/system/$(_HANDLE_SPECIAL_CHARS "$1")" "$2" <<'FACE_PY'
import sys
contexts, path, label = sys.argv[1], sys.argv[2].encode(), sys.argv[3].encode()
with open(contexts, "rb") as handle:
    data = handle.read()
kept = data.split(b"\n")
while kept and not kept[-1]:
    kept.pop()
kept = [line for line in kept if line.split(None, 1)[:1] != [path]]
kept.append(path + b" " + label)
with open(contexts, "wb") as handle:
    handle.write(b"\n".join(kept) + b"\n")
FACE_PY
}

_FACE_META()
{
    echo "system/$1 0 0 $2 capabilities=0x0" >> "$WORK_DIR/configs/fs_config-system"
    _FACE_LABELED "$1" && return 0
    echo "/system/$(_HANDLE_SPECIAL_CHARS "$1") u:object_r:system_file:s0" \
        >> "$WORK_DIR/configs/file_context-system"
}

_FACE_ENSURE_DIR()
{
    [ -d "$FACE_SYSTEM/$1" ] || return 0
    _FACE_LABELED "$1" && return 0
    _FACE_META "$1" 755
}

ONEROM="$MODPATH/onerom"

# --- 1. install what the base lacks (engine app + its config XMLs) ---
# The bio.face ENGINE APP (com.samsung.android.bio.face.service) is the face
# HAL host: it registers "samsung.face" + android.hardware.biometrics.face@1.0
# (IBiometricsFace) that the A17 framework's BioFaceHidlAdapter /
# HidlToAidlSensorAdapter wait on. The FLASHED build base is debloated of it
# entirely (pm list packages shows it absent -> isHardwareDetected stays false
# -> menu blank), so the STOCK S721B A17 apk is staged here from onerom/ into
# /system/priv-app. Deliberately NOT the N976N/A12 apk: wrong Android version,
# and a same-package duplicate that shadowed nothing useful. The OneROM NATIVE
# payload is NOT used wholesale (its raw faced without the a12 preload/seclabel
# faced.rc makes faced exit(3), and its 353K S10-derived libFaceService is a
# different engine variant): the native engine is restored from the STOCK
# S721B image in section 1b, and section 1b2 then re-binds the engine's C++
# containers to same-version A12 copies (facePort method).
_FACE_INSTALL_DIR()
{
    local SRC="$ONEROM/system/$1"
    [ -d "$SRC" ] || return 0
    while IFS= read -r F; do
        local REL="${F#"$SRC"/}"
        case "$REL" in
            init/faced.rc) continue ;;  # base ships the correct one (a12 preload + seclabel)
        esac
        local DEST="$1/$REL"
        mkdir -p "$FACE_SYSTEM/$(dirname "$DEST")"
        _FACE_ENSURE_DIR "$(dirname "$DEST")"
        EVAL "cp -a \"$F\" \"$FACE_SYSTEM/$DEST\"" || exit 1
        local MODE=644
        case "$DEST" in bin/*) MODE=755 ;; esac
        EVAL "chmod $MODE \"$FACE_SYSTEM/$DEST\"" || exit 1
        _FACE_META "$DEST" "$MODE"
    done < <(find "$SRC" -type f)
}

# --- 1b. restore the NOTE10 native face engine if the build base lacks it ---
# Build inputs for this device have shipped without the whole native face
# engine (faced the daemon, the face libs and the face HAL stubs), which is
# exactly the "face daemon not available" / NPE-on-IFaceDaemon state the app
# hits when it boots with no engine. The files below are the NOTE10 engine set
# (faced_real, libFaceService + libsecfr_engine/libsecfr_model/libteecl,
# hw/face.default.so, the face HAL libs). The old /system/lib64/a12 LD_PRELOAD
# scheme is GONE: faced_real runs on the A17 system libs, and facePort §7
# rebinds the engine's C++ containers to the private A12 copies in 1b2. They
# are installed per-file only when the target is missing them, so a base that
# already ships the stack is left untouched. This mirrors facePort sections
# 3/4/6/7 (copy the stock .so / HAL libs into the tree). A per-target
# native/<codename>/system set overrides the shared native/system set; the
# shared set is the N976N Note10 family fallback.
#
_FACE_INSTALL_NATIVE()
{
    local SRC="$FACE_NATIVE/system"
    [ -d "$SRC" ] || return 0
    local REL DEST MODE
    while IFS= read -r F; do
        REL="${F#"$SRC"/}"
        DEST="$REL"
        [ -f "$FACE_SYSTEM/$DEST" ] && continue   # base already ships this file
        mkdir -p "$FACE_SYSTEM/$(dirname "$DEST")"
        _FACE_ENSURE_DIR "$(dirname "$DEST")"
        EVAL "cp -a \"$F\" \"$FACE_SYSTEM/$DEST\"" || exit 1
        MODE=644
        case "$DEST" in bin/*) MODE=755 ;; esac
        EVAL "chmod $MODE \"$FACE_SYSTEM/$DEST\"" || exit 1
        _FACE_META "$DEST" "$MODE"
        # faced runs in u:r:faced:s0 via faced.rc's seclabel; the wrappers must
        # be the domain entrypoints, not plain system_file, or exec is denied.
        case "$DEST" in
            bin/faced|bin/faced_real)
                _FACE_FORCE_LABEL "$DEST" "u:object_r:faced_exec:s0" ;;
        esac
    done < <(find "$SRC" -type f)
}

_FACE_INSTALL_NATIVE

# --- 1b2. facePort §7 runtime set (FORCED overwrite) ---
# The NOTE10 engine (libFaceService, A12 binary) runs against the A17 system
# libs with NO a12 LD_PRELOAD. Its C++ containers (SortedVector/ALooper) are
# private same-version A12 copies: libutils_face.so + libstagefright_foundation_
# face.so, bound via DT_NEEDED in the shipped libFaceService.so (facePort
# section 7), so the engine runtime is not corrupted by the A17 copies.
# libface_shim.so is the FIRST NEEDED of libFaceService and interposes
# BufferQueue::createBufferQueue / BufferItem so the A17 framebuffer layout
# satisfies the engine (9.0 working branch, byte-identical payload). The whole
# native set below plus this shim is the 9.0 star-a17-kernel-stage1 working
# reference, with ONE delta derived from this base's libgui: the legacy
# android::Surface ctor slot inside libface_shim.so.
# Device-proven base (see native/system/lib64/BASE_LIBGUI_PROOF.md, on-device
# dump of /system/lib64/libgui.so a4dd8b3c): the base does NOT export the legacy
# 3-arg android::Surface ctor libFaceService.so references (HAL dlopen -22), but
# DOES export the 4-arg std::optional<SurfaceConfig> variant, which is exactly
# the shim's dlsym target (nullopt config). So the shim builds a genuine
# base-ABI Surface with no S721B/libgui clone (a whole-clone made faced_real
# balloon ~15GB RSS and watchdog-reboot - two observations). platform
# libgui.so/libui.so remain the providers. face_shim.c in files/ is the source
# of this shim for reproduction. The shipped faced.rc (no a12 setenv) is
# force-copied too.
# All these .so get u:object_r:system_lib_file:s0 (OneROM convention). The same
# per-target native/<codename>/system override applies.
_FACE_INSTALL_PRIVLIBS()
{
    local REL DEST MODE SRC
    while IFS= read -r REL; do
        DEST="$REL"
        SRC="$FACE_NATIVE/system/$REL"
        [ -f "$SRC" ] || SRC="$MODPATH/native/system/$REL"
        mkdir -p "$FACE_SYSTEM/$(dirname "$DEST")"
        _FACE_ENSURE_DIR "$(dirname "$DEST")"
        EVAL "cp -a \"$SRC\" \"$FACE_SYSTEM/$DEST\"" || exit 1
        MODE=644
        EVAL "chmod $MODE \"$FACE_SYSTEM/$DEST\"" || exit 1
        _FACE_META "$DEST" "$MODE"
        case "$DEST" in
            *.so) _FACE_FORCE_LABEL "$DEST" "u:object_r:system_lib_file:s0" ;;
        esac
    done < <(printf '%s\n' \
        "lib64/libFaceService.so" \
        "lib64/libutils_face.so" \
        "lib64/libstagefright_foundation_face.so" \
        "lib64/libface_shim.so" \
        "etc/init/faced.rc")
}
_FACE_INSTALL_PRIVLIBS
_FACE_INSTALL_DIR etc
_FACE_INSTALL_DIR priv-app/BioFaceService

# Route enrollment preview frames to the Surface owned by FaceEnrollActivity.
# The module stages this APK immediately above, so APPLY_PATCH decodes the exact
# payload that will be assembled into the ROM.
APPLY_PATCH "system" "system/priv-app/BioFaceService/BioFaceService.apk" \
    "$MODPATH/BioFaceService.apk/0001-Route-enroll-preview-to-client-surface.patch"

# 0002: when the AIDL daemon (com.samsung.android.bio.face.IFaceDaemon, served by
# faced_real) has not registered yet, getDaemonAIDL() returns null and the stock
# Daemon classes invoke IFaceDaemon.* on it -> NPE -> the engine app crash-loops
# every bind (events.log: FaceService.java:126 IFaceDaemon request on null).
# Decode of the S721B engine shows FIVE unguarded AIDL entry points the
# framework can dispatch (request/preEnroll/getAuthenticatorId/enumerate/
# postEnroll; challenge path goes through preEnroll, not request). Guard each and
# fast-fail -1 (matching the N976N "no faced!" semantics); getDaemonAIDL()
# re-queries the sm on every call when null, so the next request succeeds once
# faced registers.
APPLY_PATCH "system" "system/priv-app/BioFaceService/BioFaceService.apk" \
    "$MODPATH/BioFaceService.apk/0002-Guard-Daemon-request-on-null-daemon.patch"

# --- 1bc. make the engine app's FaceService bindable by system_server ---
# On-device: adapter's app-bridge fallback (BioFaceHidlAdapter.ensureService)
# logs `Unable to start service cmp=com.samsung.android.bio.face.service/
# .FaceService: not found` every ~2s, so the HAL session never forms and the
# face biometry scheduler wedges (Settings' FaceChallengeStore waits forever).
# The engine app is stock/present, so the failure is cross-process component
# resolution: a <service> with no intent-filter defaults to non-exported, and
# on this platform system_server cannot resolve a non-exported component owned
# by a different package (the fallback is our port-invented route, absent from
# services.jar.stock, so the stock S721B never exercised it). Force
# android:exported on FaceService so the port's app-bridge path (adapter ->
# engine app -> faced -> NOTE10 engine, all on the system partition) can engage
# without any vendor-partition HAL. This is the target-native fix; adding the
# stock S948B/m3q vendor face HAL instead was rejected (wrong device family:
# S24 engine/camera/DSP cannot drive the Note10 hardware).
# The APK is decoded right above; fix the manifest in the decode dir so the
# pipeline's apktool rebuild carries it.
_FACE_EXPORT_SERVICE()
{
    # Match APPLY_PATCH's decode dir for this partition/file (dropping the
    # leading "system/"): $APKTOOL_DIR/system/priv-app/BioFaceService.
    local DECODED="$APKTOOL_DIR/system/priv-app/BioFaceService"
    local F="$DECODED/AndroidManifest.xml"
    [ -f "$F" ] || return 0
    if grep -q 'android:name="com.samsung.android.bio.face.service.FaceService"' "$F"; then
        python3 - "$F" <<'FACE_PY'
import re, sys
f = sys.argv[1]
s = open(f, encoding="utf-8").read()
name = 'com.samsung.android.bio.face.service.FaceService'
# Match the <service ...> open tag on its decode line; [^>]*? keeps us inside
# the tag so we never touch a sibling element or the closing </service>.
pat = re.compile(r'(<service[^>]*?android:name="' + re.escape(name) + r'"[^>]*?)(/>|>)')
def repl(m):
    seg = m.group(1)
    if "android:exported=" in seg:
        return re.sub(r'android:exported="[^"]*"', 'android:exported="true"', seg) + m.group(2)
    return seg + ' android:exported="true"' + m.group(2)
out = pat.sub(repl, s)
if out != s:
    open(f, "w", encoding="utf-8").write(out)
FACE_PY
    fi
}
_FACE_EXPORT_SERVICE

# --- 1b3. whitelist the bio.face engine app as a preload ---
# OneROM's face_unlock adds com.samsung.android.bio.face.service to
# allowed-system-preload-apps.xml so the preloaded /system/priv-app APK is
# treated as a first-class preload. Guarded: no-op when the base lacks the file
# or the entry already exists.
_FACE_ALLOW_PRELOAD()
{
    local ALLOWLIST="$WORK_DIR/system/system/etc/sysconfig/allowed-system-preload-apps.xml"
    [ -f "$ALLOWLIST" ] || return 0
    if ! grep -q 'com.samsung.android.bio.face.service' "$ALLOWLIST"; then
        sed -i 's|</config>|    <allowed-system-preload package="com.samsung.android.bio.face.service"/>\n</config>|' "$ALLOWLIST"
    fi
}
_FACE_ALLOW_PRELOAD

# --- 1c. SELinux: map the faced daemon's IFaceDaemon binder service ---
# faced_real registers "com.samsung.android.bio.face.IFaceDaemon" with
# ServiceManager. The S721B system_ext policy already defines the faced domain
# and faced_service type (a build base that carries it keeps it), but the
# service-NAME -> faced_service mapping lives in the STOCK VENDOR'S
# service_contexts, which this device's own vendor partition does not carry.
# Backfill the mapping in the platform service_contexts (guarded): with the
# stock (allow faced faced_service (service_manager (add))) rule this lets
# faced's addService succeed regardless of the vendor partition. If the stock
# system_ext policy is absent (rebuilt system_ext), also fold the faced domain
# in, guarded against duplicates — never re-declare an existing type.
_FACE_SELINUX_CIL()
{
    for P in \
        "$WORK_DIR/system/system/system_ext/etc/selinux/system_ext_sepolicy.cil" \
        "$WORK_DIR/system/system_ext/etc/selinux/system_ext_sepolicy.cil"; do
        [ -f "$P" ] && { echo "$P"; return 0; }
    done
    return 1
}
_FACE_BACKFILL_SELINUX()
{
    local SVC="$WORK_DIR/system/system/etc/selinux/plat_service_contexts"
    local LINE="com.samsung.android.bio.face.IFaceDaemon u:object_r:faced_service:s0"
    local FOUND=0
    # servicemanager reads plat, system_ext, vendor, product, and odm
    # service_contexts together. Checking only plat lets the same name exist in
    # vendor too; the duplicate then logs "Multiple same specifications for
    # com.samsung.android.bio.face.IFaceDaemon" on every boot. Append only when
    # none of the policy partitions already maps it.
    for CAND in \
        "$SVC" \
        "$WORK_DIR/system/system_ext/etc/selinux/system_ext_service_contexts" \
        "$WORK_DIR/system/system/system_ext/etc/selinux/system_ext_service_contexts" \
        "$WORK_DIR/system/vendor/etc/selinux/vendor_service_contexts" \
        "$WORK_DIR/system/system/etc/selinux/system_service_contexts" \
        "$WORK_DIR/system/product/etc/selinux/product_service_contexts" \
        "$WORK_DIR/system/odm/etc/selinux/odm_service_contexts"; do
        if [ -f "$CAND" ] && grep -qF "com.samsung.android.bio.face.IFaceDaemon" "$CAND"; then
            FOUND=1
            break
        fi
    done
    if [ "$FOUND" -eq 0 ] && [ -f "$SVC" ]; then
        printf '%s\n' "$LINE" >> "$SVC"
    fi
    local CIL
    CIL="$(_FACE_SELINUX_CIL)" || return 0
    # The stock S721B system_ext policy defines the faced types and its own
    # rules, but the facePort chain needs the binder/service_manager links
    # regardless (system_server/system_app <-> faced, and the app's facing).
    # Declare the types only when the stock policy lacks them (never re-declare
    # an existing type); ALWAYS backfill the rules, each guarded individually.
    for DEF in "(type faced)" "(roletype object_r faced)" "(type faced_exec)" \
               "(roletype object_r faced_exec)" "(type faced_service)" \
               "(roletype object_r faced_service)"; do
        grep -qF "$DEF" "$CIL" || printf '%s\n' "$DEF" >> "$CIL"
    done
    while IFS= read -r RULE; do
        [ -z "$RULE" ] && continue
        grep -qF "$RULE" "$CIL" || printf '%s\n' "$RULE" >> "$CIL"
    done <<'FACE_CIL_RULES'
(allow init faced_exec (file (read getattr map execute open)))
(allow init faced (process (transition)))
(allow faced faced_exec (file (read getattr map execute open entrypoint)))
(dontaudit init faced (process (noatsecure)))
(allow init faced (process (siginh rlimitinh)))
(typetransition init faced_exec process faced)
(allow faced servicemanager (binder (call transfer)))
(allow servicemanager faced (binder (call transfer)))
(allow servicemanager faced (dir (search)))
(allow servicemanager faced (file (read open)))
(allow servicemanager faced (process (getattr)))
(allow faced system_server (binder (call)))
(allow faced system_app (binder (call)))
(allow faced permission_service (service_manager (find)))
(allow faced activity_service (service_manager (find)))
(allow faced faced_service (service_manager (add)))
(allow system_server faced_service (service_manager (find)))
(allow system_app faced_service (service_manager (add)))
FACE_CIL_RULES
}
_FACE_BACKFILL_SELINUX

# --- 2. services.jar: add the app-bridge fallback to getIBiometricsFace() ---
# Root cause (12-03, from the FLASHED services.jar, md5 a0f28a36...): this
# build's getIBiometricsFace() ends with mDaemon==null -> "Face HAL not
# available" and the BioFaceHidlAdapter class is NOT EVEN IN THE JAR, so the
# AIDL/HIDL sensor gate (isHardwareDetected -> HidlToAidlSensorAdapter.
# isHardwareDetected -> getIBiometricsFace()) can never report a daemon and the
# face menu stays hidden. The patch wires the A17 stock app-bridge fallback
# that a different A17 revision (fabadd37...) ships: when the V3 seh HAL is
# absent, getInstance() returns a BioFaceHidlAdapter (implements the V3 seh
# HIDL ISehBiometricsFace, which the verifier accepts into the V1 mDaemon
# field exactly like the main reconnect path) whose ops bind
# com.samsung.android.bio.face.service. The new smali
# files (BioFaceHidlAdapter{,$Receiver,$FaceServiceConnection}) are ADDED by
# the same patch, decode-relative so APPLY_PATCH's patch -p1 --fuzz=0 lands:
#   isHardwareDetected -> true (menu opens)
#   enroll/auth -> sensor session -> BioFaceHidlAdapter -> app.IFaceService
#                -> faced -> NOTE10 engine
# with the A17 BiometricSetting / framework untouched.
# Use the same APPLY_PATCH + apktool.sh rebuild path as the proven A17
# default branch. The 9.5 stock services.jar is decoded, patched, and rebuilt
# by apktool.sh; do not copy a prebuilt jar.
# Apply the services.jar fallback by default (the proven default-branch path).
# STAR7_FACE_SKIP_SERVICES_JAR=1 remains as an over-ride for builds that must
# not touch HidlToAidlSensorAdapter.
if [ "${STAR7_FACE_SKIP_SERVICES_JAR:-0}" != "1" ]; then
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0001-Add-BioFaceHidlAdapter-fallback.patch"
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0003-Publish-the-enroll-preview-surface-to-the-face-adapter-95.patch"
    # 0004: the 9.5 donor hidl adapter does not ship the vendor.samsung.
    # hardware.biometrics.face V2_0/V3_0 seh interfaces BioFaceHidlAdapter
    # implements (device crash: NoClassDefFoundError on BioFaceHidlAdapter in
    # FaceProvider.<init>). Add them from the default-branch donor (SGEZK1)
    # services.jar with the getService()/Proxy machinery stripped so no R8
    # helper cross-version dep is introduced.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0004-Add-missing-seh-face-HIDL-interface-classes.patch"
    # 0005: the default-branch BioFaceHidlAdapter forwards app events into the
    # framework's HidlToAidlCallbackConverter via onAuthenticated/onError/
    # onRemoved/onEnumerate. The 9.5 converter only exposes those as HIDL
    # onTransact dispatch, so add the same public forwarding methods (mirroring
    # the default-branch converter, calling the 9.5 SemFaceAidlResponseHandler)
    # or face events would hit NoSuchMethodError.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0005-Add-BioFaceHidlAdapter-callback-forwarding-methods.patch"
    # 0006: after 0001+0005 the converter exists and the Receiver/enumerate
    # delivery paths all forward through BioFaceHidlAdapter.mCallback, but
    # setCallback(V1_0) only stores the callback when it is a V3_0 seh
    # callback. The HidlToAidlSessionAdapter always passes the V1_0
    # HidlToAidlCallbackConverter, so mCallback stays null and the scheduler's
    # InternalCleanupClient enumerate never receives onEnumerate -> the face
    # scheduler wedges on op FaceProvider$10 (State 2 forever) and enroll
    # blocks. Re-type mCallback to the common V1_0 IBiometricsFaceClientCallback
    # (the V3_0/V2_0 seh callbacks already extend it) and store the converter.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0006-Fix-BioFaceHidlAdapter-setCallback-stores-V1-converter.patch"

    # 0007: One UI 9.5 SemFaceEnrollClient assumes its session is Samsung's
    # AIDL ISessionWrapper. Our HidlToAidlSensorAdapter supplies a legacy HIDL
    # session instead. Guard optional SEH/rotation fields and take the regular
    # ISession enroll path; otherwise ClassCastException kills system_server.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0007-Guard-SemFaceEnrollClient-for-HIDL-session.patch"

    # 0008: a failed HIDL generateChallenge (including status=SUCCESS with a
    # zero value from preEnroll) must not be forwarded as a successful AIDL
    # challenge. Settings retries zero challenges recursively; report a
    # hardware error and clear the cache instead of recursing or reusing zero.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0008-Reject-empty-HIDL-face-challenge.patch"

    # 0009: the engine's preEnroll is a synchronous binder call that wedges
    # forever (40-min [41] FaceGenerateChallengeClient, events.log 2026-12-22:
    # engine alive, zero logs) when faced does not answer. 0008 only catches a
    # return with status!=0; it never sees a preEnroll that never returns. Run
    # the engine preEnroll on a daemon FutureTask thread and wait at most 2s;
    # on timeout/interrupt the challenge reports status=1 so the framework
    # unwedges no matter what faced does.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0009-Bound-preEnroll-in-BioFaceHidlAdapter-generateChallenge.patch"

    # 0010-0013: the 9.5 Sem AIDL face clients assume their session is
    # Samsung's proprietary ISessionWrapper, but our engine supplies a legacy
    # HIDL session (HidlToAidlSessionAdapter). Every unguarded
    # check-cast ... ISessionWrapper then throws ClassCastException on the
    # FaceHandler thread and kills system_server -> soft-reboot on lockscreen
    # when templates exist. Guard authentication (0010, getISessionWrapper$1 ->
    # null, doAuthenticate$1 logs "session is null"), TA load/unload
    # (0011/0012 -> report not-loaded and finish), and the FaceProvider
    # session-close teardown (0013, skip close) from the legacy adapter.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0010-Guard-SemFaceAuthenticationClient-for-HIDL-session.patch"
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0011-Guard-SemFaceTALoadClient-for-HIDL-session.patch"
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0012-Guard-SemFaceTAUnloadClient-for-HIDL-session.patch"
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0013-Guard-FaceProvider-close-for-HIDL-session.patch"
    # 0014: with a legacy HIDL session, getISessionWrapper$1 (0010) returns null,
    # so the guarded auth used to no-op and leave the face icon spinning. Route
    # that branch into the AOSP fallback (mHalInterfaceVersion=0 <2 ->
    # mSession.authenticate(opId) -> HidlToAidlSessionAdapter -> engine), the same
    # fallback Samsung's own :cond_1d invokes when mISehSession is null.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0014-Route-SemFaceAuthenticationClient-HIDL-auth-to-AOSP.patch"
    # 0015: after failed auths the lockout-reset path submits a null
    # HardwareAuthToken; HidlToAidlSessionAdapter.resetLockout used to NPE in
    # HardwareAuthTokenUtils.toByteArray and soft-rebooted system_server. Use a
    # zeroed 69-byte list so the engine still resets lockout.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0015-Guard-HidlToAidlSessionAdapter-resetLockout-null-token.patch"
    # 0016: with the legacy HIDL session the engine can report a successful
    # match with an empty hat; HidlToAidlCallbackConverter then forwards a null
    # HardwareAuthToken (its own v0<=1 branch) and SemFaceAidlResponseHandler's
    # consumer Lambda5 called toByteArray(null) -> NPE right at the first
    # successful unlock. Same zeroed 69-byte hat fallback keeps the list intact.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0016-Guard-auth-success-hat-token-in-SemFaceAidlResponseHandler-consumer.patch"
    # 0017: same null-HardwareAuthToken toByteArray guard for the two remaining
    # HidlToAidlSessionAdapter entrypoints (enroll / setFeature).
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0017-Guard-enroll-setFeature-token-in-HidlToAidlSessionAdapter.patch"
    # 0018: this build's face SensorProps report maxEnrollmentsPerUser==1, so a
    # second face ("add another") is rejected by hasReachedEnrollmentLimit before
    # the engine runs (0% + black preview). Clamp to >=5 in the aidl Sensor.
    APPLY_PATCH "system" "system/framework/services.jar" \
        "$MODPATH/services.jar/0018-Clamp-aidl-face-Sensor-enrollment-limit.patch"

    # Pre-flash guard (scripts/verify_smali_register_types.py): ART rejects at
    # class load iget/iput whose object register was clobbered with a String or
    # a foreign reference -- the exact shape that bootlooped the a1899749 build
    # (HidlToAidlSensorAdapter.getIBiometricsFace VerifyError) and slips through
    # `smali assemble`. Scan every class the face hooks touch (new, patched, and
    # the seh interfaces 0004 imports) on the decoded main dex; exit 1 refuses
    # the build. STAR7_FACE_SKIP_SMALI_VERIFY=1 bypasses the guard.
    if [ "${STAR7_FACE_SKIP_SMALI_VERIFY:-0}" != "1" ]; then
        if ! python3 "$SRC_DIR/scripts/verify_smali_register_types.py" \
            --decode-dir "$APKTOOL_DIR/system/framework/services.jar/smali" \
            --classes 'com.android.server.biometrics.sensors.face.hidl.HidlToAidlSensorAdapter,com.android.server.biometrics.sensors.face.hidl.HidlToAidlSessionAdapter,com.android.server.biometrics.sensors.face.hidl.BioFaceHidlAdapter,com.android.server.biometrics.sensors.face.hidl.BioFaceHidlAdapter$Receiver,com.android.server.biometrics.sensors.face.hidl.BioFaceHidlAdapter$FaceServiceConnection,com.android.server.biometrics.sensors.face.hidl.BioFaceHidlAdapter$GenerateChallengeCallable,com.android.server.biometrics.sensors.face.hidl.HidlToAidlCallbackConverter,com.android.server.biometrics.sensors.face.aidl.Sensor,com.android.server.biometrics.sensors.face.aidl.SemFaceEnrollClient,com.android.server.biometrics.sensors.face.aidl.SemFaceAuthenticationClient,com.android.server.biometrics.sensors.face.aidl.SemFaceTALoadClient,com.android.server.biometrics.sensors.face.aidl.SemFaceTAUnloadClient,com.android.server.biometrics.sensors.face.aidl.FaceProvider$$ExternalSyntheticLambda6,com.android.server.biometrics.sensors.face.aidl.SemFaceAidlResponseHandler$$ExternalSyntheticLambda5,vendor.samsung.hardware.biometrics.face.V2_0.ISehBiometricsFace,vendor.samsung.hardware.biometrics.face.V2_0.ISehBiometricsFace$sehGetFaceTagCallback,vendor.samsung.hardware.biometrics.face.V2_0.ISehBiometricsFace$sehGetSecurityLevelCallback,vendor.samsung.hardware.biometrics.face.V2_0.ISehBiometricsFaceClientCallback,vendor.samsung.hardware.biometrics.face.V2_0.ISehBiometricsFaceClientCallback$Proxy,vendor.samsung.hardware.biometrics.face.V3_0.ISehBiometricsFace,vendor.samsung.hardware.biometrics.face.V3_0.ISehBiometricsFaceClientCallback,vendor.samsung.hardware.biometrics.face.V3_0.ISehBiometricsFaceClientCallback$Proxy'; then
            LOGE "faceunlock: smali register-type guard FAILED (ART would reject at boot); inspect above findings"
            exit 1
        fi
    fi
fi


# --- 3. framework.jar: bio.face AIDL the app and faced bind over ---
# The pif-off control still does not boot. The face framework.jar patch adds
# app-facing bio.face AIDL and method shims; the boot runtime suspect is the
# services.jar BioFaceHidlAdapter hook. Apply the framework.jar patch by default
# and let the services.jar hook stay skipped (see STAR7_FACE_SKIP_SERVICES_JAR)
# so one build isolates the services.jar hook.
if [ "${STAR7_FACE_SKIP_FRAMEWORK_JAR:-0}" != "1" ]; then
DECODE_APK "system" "system/framework/framework.jar"
FRAMEWORK_DECODE="$APKTOOL_DIR/system/framework/framework.jar"
rm -f "$FRAMEWORK_DECODE"/smali_classes6/com/samsung/android/bio/face/IFaceService*.smali \
      "$FRAMEWORK_DECODE"/smali_classes6/com/samsung/android/bio/face/IFaceDaemon*.smali \
      "$FRAMEWORK_DECODE"/smali_classes6/com/samsung/android/bio/face/IFaceDaemonCallback*.smali
# Only the IBiometricService *interface* is moved to classes7 so the app's
# invoke-interface resolves the added sem* methods below. The stock framework
# keeps everything else untouched (so no A12-era whole-class rewrites of
# DisplayManager/InputManager/PowerManager/IBiometricService$Stub are staged:
# the donor reference ROM does not touch framework.jar, and those rewrites
# would regress A17-only APIs). IBiometricService$Stub and $Stub$Proxy stay in
# smali_classes2.
for CLASS in android/hardware/biometrics/IBiometricService.smali; do
    EVAL "rm -f \"$FRAMEWORK_DECODE/smali_classes2/$CLASS\" \
        \"$FRAMEWORK_DECODE/smali_classes3/$CLASS\"" || exit 1
done
# 9.5's framework.jar is a DEX 041 container. Depending on how the build's
# apktool/baksmali exposes its logical DEX units, the bio.face classes may land
# in smali_classes7 (9.0 layout) or in the single smali/ tree. Use the same
# directory the decode actually produced instead of assuming classes7.
FRAMEWORK_DEX_DIR="$FRAMEWORK_DECODE/smali_classes7"
[ -d "$FRAMEWORK_DEX_DIR" ] || FRAMEWORK_DEX_DIR="$FRAMEWORK_DECODE/smali"
if [ -d "$FRAMEWORK_DEX_DIR" ]; then
    cp -a "$MODPATH/framework.jar/smali_classes7/." "$FRAMEWORK_DEX_DIR/"
else
    LOGE "framework.jar decode has no smali or smali_classes7"
    exit 1
fi

# The BioFace app calls semGetFailedAttempts/semAddFailedAttempt/
# semResetFailedAttempts on IBiometricService (FaceService.getLockoutModeForUser
# during startAuthentication). The stock A17 interface/Proxy only have
# semGetPromptInfo, so those three calls would hit an absent method and the app
# dies with AbstractMethodError. Inject local no-op overrides into the base's
# Proxy so the lockout query returns "not locked" instead of crashing. The
# methods are added only if missing; semGetPromptInfo is NOT re-added because
# the A17 Proxy already implements it (a second definition would be a landmine).
find "$FRAMEWORK_DECODE" -name 'IBiometricService$Stub$Proxy.smali' -print0 2>/dev/null |
while IFS= read -r -d '' IBIO_PROXY; do
    grep -q "^\.method public semGetFailedAttempts(I)I" "$IBIO_PROXY" && continue
    cat >> "$IBIO_PROXY" <<'IBIO_SMALI'

.method public semGetFailedAttempts(I)I
    .locals 0

    const/4 v0, 0x0

    return v0
.end method

.method public semResetFailedAttempts(II)V
    .locals 0

    return-void
.end method

.method public semAddFailedAttempt(II)V
    .locals 0

    return-void
.end method
IBIO_SMALI
done

# The A12-era BioFace app also calls DisplayManager.convertToBacklight(F)I
# (FaceService.onCreate) and InputManager.getLidState()I (FaceUtils), but the
# A17 base's DisplayManager/InputManager no longer declare them, so the app
# dies with NoSuchMethodError before it ever binds faced (observed in the
# 12-03 boot log). The server side already exists (DisplayManager.
# convertToBrightness / IInputManager.getLidState), so only the two thin
# wrappers are injected; skip if the base already carries them.
_FACE_INJECT_METHOD()
{
    local FILE="$1" GUARD="$2"
    [ -f "$FILE" ] || return 0
    grep -qF "$GUARD" "$FILE" && return 0
    local BLOCK
    BLOCK="$(cat)"
    python3 - "$FILE" "$BLOCK" <<'FACE_PY'
import sys
path, block = sys.argv[1], sys.argv[2]
data = open(path, encoding="utf-8").read()
idx = data.find(".method ")
if idx < 0:
    idx = len(data)
data = data[:idx] + block + "\n" + data[idx:]
open(path, "w", encoding="utf-8").write(data)
FACE_PY
}

_FACE_INJECT_METHOD \
    "$FRAMEWORK_DECODE/smali_classes2/android/hardware/display/DisplayManager.smali" \
    "convertToBacklight(F)I" <<'FACEDM'

.method public blacklist convertToBacklight(F)I
    .locals 1
    .param p1, "nits"    # F

    invoke-virtual {p0, p1}, Landroid/hardware/display/DisplayManager;->convertToBrightness(F)I

    move-result v0

    return v0
.end method
FACEDM

_FACE_INJECT_METHOD \
    "$FRAMEWORK_DECODE/smali_classes2/android/hardware/input/InputManager.smali" \
    "getLidState()I" <<'FACEIM'

.method public blacklist getLidState()I
    .locals 2

    :try_start_0
    iget-object v0, p0, Landroid/hardware/input/InputManager;->mIm:Landroid/hardware/input/IInputManager;

    invoke-interface {v0}, Landroid/hardware/input/IInputManager;->getLidState()I

    move-result v0
    :try_end_0
    .catch Landroid/os/RemoteException; {:try_start_0 .. :try_end_0} :catch_0

    return v0

    :catch_0
    move-exception v0

    invoke-virtual {v0}, Landroid/os/RemoteException;->rethrowFromSystemServer()Ljava/lang/RuntimeException;

    move-result-object v1

    throw v1
.end method
FACEIM

# BioFaceService calls this Samsung PowerManager API while restoring display
# brightness after camera close. Add the facePort-compatible wrapper only when
# the base binder interface exposes the backend method; otherwise fail the build
# rather than ship a wrapper that will fail at runtime.
POWER_MANAGER_SMALI="$FRAMEWORK_DECODE/smali_classes3/android/os/PowerManager.smali"
IPOWER_MANAGER_SMALI="$(find "$FRAMEWORK_DECODE" -type f -path '*/android/os/IPowerManager.smali' -print -quit 2>/dev/null)"
if [ ! -f "$POWER_MANAGER_SMALI" ]; then
    LOGE "framework.jar has no classes3/android/os/PowerManager.smali"
    exit 1
fi
if [ -z "$IPOWER_MANAGER_SMALI" ] || ! grep -qF 'setAutoBrightnessLimit(IIZ)V' "$IPOWER_MANAGER_SMALI"; then
    LOGE "IPowerManager.setAutoBrightnessLimit(IIZ)V is absent; refusing an unsafe compatibility shim"
    exit 1
fi
_FACE_INJECT_METHOD \
    "$POWER_MANAGER_SMALI" \
    ".method public whitelist semSetAutoBrightnessLimit(II)V" <<'FACEPM'

.method public whitelist semSetAutoBrightnessLimit(II)V
    .locals 2

    :try_start_0
    iget-object v0, p0, Landroid/os/PowerManager;->mService:Landroid/os/IPowerManager;

    const/4 v1, 0x0

    invoke-interface {v0, p1, p2, v1}, Landroid/os/IPowerManager;->setAutoBrightnessLimit(IIZ)V
    :try_end_0
    .catch Landroid/os/RemoteException; {:try_start_0 .. :try_end_0} :catch_0

    goto :goto_0

    :catch_0
    move-exception v0

    :goto_0
    return-void
.end method
FACEPM
fi

# --- 3.5. build.prop: claim the system device the face engine keys off ---
# The device follows the build target (d1/d1xks/d2s/d2x/d2xks), NOT the
# S10/beyondx identity the facePort README uses. libsecfr keys off
# ro.product.device (facePort section 10); a wrong device flips flags for a
# second depth camera / TEE data the model does not have. Only write
# ro.product.system.device: ro.product.system.model/name belong to the
# China/base identity (china-apks writes SM-S9260/e2qzcx) and must not be
# overwritten with the target codename. brand/manufacturer are not part of the
# face-engine identity; leave them untouched.
FACE_NAME="${TARGET_CODENAME:-d2xks}"
FACE_DEVICE="${FACE_NAME%ks}"
SYS_BUILD_PROPS="$WORK_DIR/system/system/build.prop"
if [ -f "$SYS_BUILD_PROPS" ]; then
    P="ro.product.system.device=$FACE_DEVICE"
    grep -qxF "$P" "$SYS_BUILD_PROPS" || echo "$P" >> "$SYS_BUILD_PROPS"
else
    LOGE "system build.prop not found at $SYS_BUILD_PROPS"
fi

# --- 4. BioFaceService.apk: the engine app is staged from the STOCK A17 base ---
# On-device evidence: the flashed build has NO com.samsung.android.bio.face.
# service at all (pm list packages -> absent; am start-service -> "not found"),
# even though the S721B reference system_ext ships it. A debloated system_ext
# stripped the app, and without it the face HALs (samsung.face / @1.0) are never
# registered, so isHardwareDetected stays false and the face menu is blank at
# step 1. The correct A17 apk (lifts the samsung.face + IBiometricsFace HAL
# host) is staged from the S721B base into /system/priv-app by section 1. We
# deliberately do NOT use the N976N/A12 apk (wrong Android version; it did
# register its HAL in the donor build, but on A17 it is not the engine the
# restartable framework binds). classes.jar is not merged: the AIDL the app
# binds (IFaceDaemon/IFaceDaemonCallback, IFaceService/IFaceServiceReceiver)
# resolve from framework.jar on the boot classpath (section 3).
