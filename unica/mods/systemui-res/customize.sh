# Restore two SystemUI private attributes (stack_max_size, viewType) that the
# 9.5 donor no longer packages; aapt2 aborts the SystemUI rebuild without them.
#
# Only write when a decoded layout actually references one of the two
# attributes and the decoded tree lacks a definition for it; donors that ship
# the definitions keep the decoded tree untouched.

SYSTEMUI="$APKTOOL_DIR/system_ext/priv-app/SystemUI/SystemUI.apk"
ATTRS="$SYSTEMUI/res/values/attrs.xml"

DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk" || exit 1

# Only touch the decoded tree when a layout actually references one of these
# attributes. Donors that carry the definitions (or never reference them) keep
# their resources byte-for-byte identical to the stock decode.
STACK_REF=$(grep -rl "stack_max_size" "$SYSTEMUI/res/layout" 2>/dev/null | head -n 1)
VIEW_REF=$(grep -rl "viewType" "$SYSTEMUI/res/layout" 2>/dev/null | head -n 1)

if [ -z "$STACK_REF" ] && [ -z "$VIEW_REF" ]; then
    LOG "SystemUI layouts do not reference the missing attributes"
    return 0
fi

append_attr()
{
    local atname="$1" atfmt="$2" atfile="$3"
    if grep -q "name=\"$atname\"" "$atfile"; then
        return 0
    fi
    sed -i "/<\/resources>/i\    <attr name=\"$atname\" format=\"$atfmt\" \/>" "$atfile"
    LOG "- Declared missing SystemUI attribute $atname"
}

if [ ! -d "$SYSTEMUI/res/values" ]; then
    mkdir -p "$SYSTEMUI/res/values"
fi

if [ ! -f "$ATTRS" ]; then
    printf '%s\n' \
        '<?xml version="1.0" encoding="utf-8"?>' \
        '<resources>' \
        '    <attr name="stack_max_size" format="integer" />' \
        '    <attr name="viewType" format="string" />' \
        '</resources>' > "$ATTRS"
    LOG "- Created SystemUI res/values/attrs.xml with missing attributes"
else
    append_attr "stack_max_size" "integer" "$ATTRS"
    append_attr "viewType" "string" "$ATTRS"
fi