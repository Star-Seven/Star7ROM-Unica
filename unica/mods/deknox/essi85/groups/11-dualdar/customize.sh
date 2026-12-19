# DualDAR (bin + init rc + libs)
# Paired framework change: knoxsdk/SecSettings/StorageManager version patches
# That patch does NOT apply to the A17 tree yet; enabling this group without it
# deletes a component that system_server still binds to.

DELETE_FROM_WORK_DIR "system" "system/bin/dualdard"
DELETE_FROM_WORK_DIR "system" "system/etc/init/dualdard.rc"
DELETE_FROM_WORK_DIR "system" "system/lib64/libdualdar.so"
DELETE_FROM_WORK_DIR "system" "system/lib64/aidl_comm_ddar_client.so"
DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.tlc.ddar-V1-ndk.so"
