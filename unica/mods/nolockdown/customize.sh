# Keep the power menu at the four stock items. With a secure lock set, the
# framework appends a fifth Lockdown entry that breaks the 2x2 grid; void the
# strategy so the toggle stays inert.
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes6/com/samsung/android/globalactions/features/LockdownModeStrategy.smali" "null" \
    "onCreateActions(Lcom/samsung/android/globalactions/presentation/SamsungGlobalActions;)V"
