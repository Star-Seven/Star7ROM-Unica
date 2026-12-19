#!/system/bin/sh
# One-shot face-unlock diagnostic. Run once on the device (root or shell) and
# send the saved output back. It snapshots every layer side by side so a single
# run closes the remaining gap instead of ad-hoc flicking between logs.
#   adb push tools/face-diagnose.sh /data/local/tmp/
#   adb shell sh /data/local/tmp/face-diagnose.sh
#   adb pull /sdcard/face-diagnose.txt ./
OUT=/sdcard/face-diagnose.txt
: > "$OUT" 2>/dev/null || OUT=/data/local/tmp/face-diagnose.txt
log() { echo "[$1]" | tee -a "$OUT"; }
run() { echo "## $*" | tee -a "$OUT"; sh -c "$*" 2>&1 | tee -a "$OUT"; echo | tee -a "$OUT"; }

log "identity"
run getprop ro.product.model
run getprop ro.product.device
run getprop ro.csc.sales_code
run getprop ro.boot.sales_code
run getprop ro.build.fingerprint
run getprop ro.build.version.release
run getprop ro.build.version.incremental

log "faced process"
run "ps -A | grep -iE 'faced|face'"
run "ls -lZ /system/bin/faced*"
run "ls -lZ /system/etc/init/faced.rc 2>/dev/null"
run "cat /system/etc/init/faced.rc 2>/dev/null"

log "faced crash forensics"
run "getprop | grep -E '^\[(init\.svc\.faced|init\.svc_debug_pid\.faced|sys\.init\.updatable_crashing_process_name|ro\.boottime\.faced)\]:'"
run "logcat -d -b all 2>/dev/null | grep -iE 'faced' | head -150"
run "logcat -d -b crash 2>/dev/null | tail -300"
run "dmesg | grep -iE 'faced|CANNOT LINK|Fatal signal|SIGSEGV|SIGABRT' | head -80"
run "ps -A | grep -iE 'teed|teei|ion|tee|faced'"
# Do not stop init's production faced service or launch a second copy by hand.
# The previous manual test left init.svc.faced=stopped and invalidated later
# daemon/enrollment observations. Capture state only; use a controlled reboot or
# a separately authorized test build for executable-level experiments.
log "non-invasive daemon check (manual faced launch skipped)"
run "getprop | grep -E '^\[(init\.svc\.faced|init\.svc_debug_pid\.faced)\]:'"
run "service check com.samsung.android.bio.face.IFaceDaemon 2>&1"
run "find /vendor /system -maxdepth 4 -name 'faced*.rc' -o -maxdepth 4 -name '*face*.rc' 2>/dev/null"
run "ls /vendor/etc/init/ 2>/dev/null | grep -iE 'face'"
run "cat /vendor/etc/vintf/manifest*.xml 2>/dev/null | grep -iE 'face' | head -20"
run "dumpsys -l 2>/dev/null | grep -iE 'face|bio'"

log "face payload on disk"
run "ls -l /system/lib64/a12/ 2>/dev/null | head -20"
run "ls -l /system/lib64/libFaceService.so /system/lib64/libsecfr_engine.so /system/lib64/libsecfr_model.so /system/lib64/libsavscmn.so /system/lib64/libteecl.so /system/lib64/hw/face.default.so 2>/dev/null"
run "ls -lZ /system/priv-app/BioFaceService/BioFaceService.apk 2>/dev/null"

log "faced runtime native library identity"
# setPreviewTarget() in the investigated libFaceService calls setPreviewWindow()
# through a PLT entry.  The latter always logs the FaceDisplayManager tag in the
# matching binary, so a successful setPreviewTarget with no such line can mean
# that faced loaded a different copy (or that symbol interposition redirected
# the call).  Capture both the live mapping and the on-disk digest without
# changing the process or restarting the daemon.  Default `ps -A` starts with
# USER, not PID, so request explicit columns before extracting the process ID.
run "pids=\$(ps -A -o PID,NAME 2>/dev/null | awk '\$2 == \"faced_real\" {print \$1}'); if [ -z \"\$pids\" ]; then echo PID_NOT_FOUND: faced_real; else for p in \$pids; do echo PID=\$p; readlink /proc/\$p/exe 2>/dev/null; grep -E 'libFaceService|libface_shim|libgui\.so|libutils_face|libstagefright.*face' /proc/\$p/maps 2>/dev/null; done; fi"
run "for f in /system/lib64/libFaceService.so /system/lib64/libface_shim.so /system/lib64/libutils_face.so /system/lib64/libstagefright_foundation_face.so; do if [ -r \"\$f\" ]; then sha256sum \"\$f\"; else echo MISSING \"\$f\"; fi; done"
run "logcat -d -b all 2>/dev/null | grep -iE 'sec_fr_FaceDisplayManager|sec_fr_NativeFaceService|setPreviewWindow|setPreviewProperty|onChangePreviewProperty|setPreviewWindowResolution|setPreviewWindowTransform' | tail -400"

log "binder services (face)"
run "service list | grep -iE 'face|bio'"
run "service check com.samsung.android.bio.face.IFaceDaemon 2>&1"
run "service check com.samsung.android.bio.face.IFaceService 2>&1"
run "service check face 2>&1"
run "su -c 'lshal 2>/dev/null | grep -iE \"face|bio\"'" 2>/dev/null
run "su -c 'cmd vintf list 2>/dev/null | grep -iE \"face|bio\"'" 2>/dev/null

log "face app layer (base A17 com.samsung.android.bio.face.service)"
run "pm list packages | grep -iE 'bio\.face|faceservice|BiometricSetting'"
run "dumpsys package com.samsung.android.bio.face.service 2>&1 | grep -E 'versionCode|versionName|enabled=|stopped=|User 0|pkg=|codePath|primaryCpu' | head -20"
run "ps -A | grep -iE 'bio.face|BioFace|faceservice'"
run "dumpsys activity services com.samsung.android.bio.face.service 2>&1 | grep -iE 'ServiceRecord|intent=|packageName|appProcess|binder' | head -15"
run "getprop | grep -iE 'face|bio\.|biometrics'"

log "face app start attempt (base bound FaceService -> HALs)"
run "cmd package set-stopped-state --user 0 com.samsung.android.bio.face.service false 2>&1"
run "am start-foreground-service -n com.samsung.android.bio.face.service/com.samsung.android.bio.face.service.FaceService 2>&1"
run "am start-service -n com.samsung.android.bio.face.service/com.samsung.android.bio.face.service.FaceService 2>&1"
run "sleep 3"
run "ps -A | grep -iE 'bio.face|BioFace'"
run "service list | grep -iE 'face|bio'"
run "service check com.samsung.android.bio.face.IFaceDaemon 2>&1"
run "service check face 2>&1"
run "su -c 'lshal 2>/dev/null | grep -iE \"face|bio\"'" 2>/dev/null
run "logcat -d -b main -b system 2>/dev/null | grep -iE 'bio.face|BioFaceService|samsung.face|FaceDaemon|faced' | tail -30"

log "vendor face HAL (device original vendor, not in our system image)"
run "getprop | grep -iE 'ro.vendor.build|ro.product.vendor|ro.build.fingerprint|ro.boot.hardware|ro.board.platform'"
run "cat /vendor/etc/vintf/manifest.xml 2>/dev/null | grep -iE 'face|biometric|wosface|samsung' | head -20"
run "ls -l /vendor/etc/vintf/manifest/ 2>/dev/null | head"
run "ls -l /vendor/etc/init/ /vendor/bin/hw/ /vendor/lib64/hw/ 2>/dev/null | grep -iE 'face|bio'"
run "cmd vintf list 2>&1 | grep -iE 'face|bio' | head; cmd vintf list legacy 2>&1 | grep -iE 'face|bio' | head" 2>/dev/null
run "cat /vendor/etc/selinux/vendor_sepolicy.cil 2>/dev/null | grep -iE 'face' | head" 2>/dev/null

log "A: app-bridge daemon (BioFaceHidlAdapter, route A)"
# After the services.jar patch the base's BioFaceHidlAdapter fallback must run on
# the first face access: it logs "Starting BioFaceService..." and
# "Connected to samsung.face via bind", then isHardwareDetected() flips true and
# enroll/auth reach the app -> faced -> NOTE10 engine. Absence of the bind logs =
# the reconnect still dies before the fallback (e.g. the patch drifted / did not
# apply; check the build log for a PATCH_DRIFT warning on services.jar).
run "logcat -d -b all 2>/dev/null | grep -iE 'BioFaceHidlAdapter|Connected to samsung.face|Starting BioFaceService|samsung.face service not available' | tail -40"
run "logcat -d -b all 2>/dev/null | grep -iE 'HidlToAidlSensorAdapter|Face HAL not available|NoSuchElementException|SemFaceServiceExImpl|Failed to get face HAL' | tail -40"
run "service check com.samsung.android.bio.face.IFaceDaemon 2>&1; service list | grep -iE 'face|bio'"
run "dumpsys activity services com.samsung.android.bio.face.service 2>&1 | grep -iE 'ServiceRecord|intent=|connected|appProcess' | head -15"
run "ps -A | grep -iE 'bio.face|BioFace|faced'"

log "selinux"
run getenforce
run "dmesg | grep -iE 'avc:.*faced|avc:.*bio_face|SELinux.*denied' | tail -60"
run "logcat -d -b events 2>/dev/null | grep -iE 'avc|faced' | tail -20"

log "daemon log"
run "logcat -d -b main -b system 2>/dev/null | grep -iE 'BioFace|FaceService|faced|SemFace|faceShim' | tail -250"

log "enrollment app surface callbacks"
# Run this script while the enrollment screen is still open.  These lines are
# intentionally collected separately from the daemon log: absence of
# onSurfaceTextureAvailable/surfaceIsReady is an app-side failure, while a
# present callback only proves that the Java Surface object was created.
run "logcat -d -b main -b system 2>/dev/null | grep -iE 'SemBioFaceViewManager|SemBioFaceService|BSS_FaceEnrollActivity|FaceEnrollActivity|onImageProcessed|onEnrollmentFrame|FacePreview|mCameraPreview|YuvImage|Bitmap|onSurfaceTextureAvailable|onSurfaceTextureUpdated|onSurfaceTextureDestroyed|Surface is available|surfaceIsReady|setPreviewTarget|setEnrollLayout|renderFrame|queueBuffer|onPreviewFrame|mIsSurfaceTextureUpdated' | tail -500"

log "SurfaceFlinger layers during/after enrollment"
run "dumpsys SurfaceFlinger --list 2>&1 | grep -iE 'BioFace|SemBioFace|face|media|TextureView'"
run "dumpsys SurfaceFlinger 2>&1 | grep -iE -C 8 'BioFace|SemBioFace|face|media|TextureView' | head -500"
run "dumpsys window windows 2>&1 | grep -iE -C 8 'BioFace|SemBioFace|bio\.face|face|mObscured|shown frame|surface' | head -500"

log "framework face state"
run "cmd locksettings get-biometric-type 2>&1"
run "settings get system lockscreen.samsung_biometric 2>&1"
run "settings get secure lockscreen.samsung_biometric 2>&1"
run "settings get global samsung_new_biometrics_enable 2>&1"
run "settings get secure biometric_face_enabled 2>&1"
run "cmd face 2>&1"
run "dumpsys biometric 2>&1 | grep -iE 'sensor|face|enabled' | head -30"

log "uimode / face support flags"
run "getprop | grep -i face"
run "dumpsys package com.samsung.android.bio.face 2>&1 | grep -E 'versionName|enabled|stopped|system=' | head"


log "selinux running policy (binary, for offline analysis)"
run "getenforce"
echo "## faced types present in the RUNNING policy (binary string table)?" | tee -a "$OUT"
timeout 10 su -c "strings /sys/fs/selinux/policy 2>/dev/null | grep -xE 'faced|faced_exec|faced_service|faced_service_exec|face_service'" 2>&1 | tee -a "$OUT"
echo "(empty = the running policy has NO faced types -> the precompiled policy is stale/missing the face domain)" | tee -a "$OUT"
echo "## full policy pull (optional, for deeper offline analysis)" | tee -a "$OUT"
timeout 10 su -c "dd if=/sys/fs/selinux/policy of=/sdcard/policy.bin bs=1M 2>&1; echo EC=\$?" 2>&1 | tee -a "$OUT"
ls -l /sdcard/policy.bin 2>/dev/null | tee -a "$OUT"
echo | tee -a "$OUT"
log "camera (for the enrollment preview path)"
run "dumpsys camera 2>&1 | grep -iE 'id_[0-9]|facing|firmware' | head -20"
run "ls -l /vendor/lib64/hw/camera.* /system/lib64/hw/camera.* 2>/dev/null | head"

echo "saved: $OUT"
