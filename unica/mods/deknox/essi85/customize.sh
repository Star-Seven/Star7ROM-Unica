# Knox removal for essi85, split into independent groups so that a boot hang
# can be bisected. Each groups/<NN-name>/ directory is applied in name order
# and skipped when it holds a "disable" file:
#
#   touch unica/mods/deknox/essi85/groups/21-knox-apks/disable
#
# Touching "disable" in this directory disables the module entirely.
# Groups whose upstream framework patch does not apply to the A17 tree stay
# disabled; deleting their payload without the patch removes something that
# system_server still binds to at boot.
for _deknox_group in "$MODPATH"/groups/*/; do
    _deknox_group="${_deknox_group%/}"

    if [ -f "$_deknox_group/disable" ]; then
        LOG "- deknox: skipping \"${_deknox_group##*/}\""
        continue
    fi

    LOG_STEP_IN "- deknox: ${_deknox_group##*/}"
    . "$_deknox_group/customize.sh"
    LOG_STEP_OUT
done
unset _deknox_group
