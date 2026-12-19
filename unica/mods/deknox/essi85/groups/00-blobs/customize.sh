# ADD_TO_WORK_DIR blobs from other firmwares (needs a26xxx / gts10fewifixx / pa3qxxx downloaded)
# No paired framework change upstream.

# Needs donor firmwares that this repo does not download; keep disabled unless
# you add them, otherwise ADD_TO_WORK_DIR aborts the build.
ADD_TO_WORK_DIR "a26xxx" "system" "."
ADD_TO_WORK_DIR "gts10fewifixx" "system" "."
ADD_TO_WORK_DIR "pa3qxxx" "system" "system/lib64/aidl_comm_iccc_client.so"
ADD_TO_WORK_DIR "pa3qxxx" "system" "system/lib64/vendor.samsung.hardware.tlc.iccc-V3-ndk.so"
