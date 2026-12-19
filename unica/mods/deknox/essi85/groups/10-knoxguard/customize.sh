# KnoxGuard
# Paired framework change: the SystemServer service-start bypass ships in
# unica/mods/knoxpatch/smali/system/framework/services.jar/0001-Disable-
# unsupported-KnoxGuard-service.patch (base copy on 9.0/A16, oneui95 copy on
# API 37), so system_server never starts the unsupported AIDL KG consumer.
# Keep the dormant multilib client libraries; persistent KG state in /data and
# every hardware-backed security partition are left untouched.

DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxGuard"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.kgclient.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/signature-permissions-com.samsung.android.kgclient.xml"
