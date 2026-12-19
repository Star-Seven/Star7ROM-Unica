# HDM (Knox device management)
# Paired framework change: services.jar/0005-Nuke-HDMService.patch
# That patch does NOT apply to the A17 tree yet; enabling this group without it
# deletes a component that system_server still binds to.

DELETE_FROM_WORK_DIR "system" "system/priv-app/HdmApk"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.hdmapp.xml"
