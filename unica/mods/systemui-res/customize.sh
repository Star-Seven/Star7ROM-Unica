# Restore two SystemUI private attributes that the 9.5 (s26u95) donor no longer
# carries in its packaged resource table.
#
# res/layout/sec_ongoing_card_root_layout.xml sets app:stack_max_size on
# CardStackView and res/layout/status_bar_expanded.xml sets app:viewType on
# QSTouchAwareFrameLayout, but neither name survives in SystemUI's
# resources.arsc (they are not packaged as public entries). aapt2 relinks every
# resource when SystemUI is rebuilt, so it aborts with
# "attribute xxx (aka com.android.systemui:xxx) not found". Declaring the two
# attributes in a fresh res/values/attrs.xml gives aapt2 the definitions it
# needs. The formats match the compiled layout values: stack_max_size is a
# literal integer (TYPE_INT_DEC 0x3) and viewType carries the plugin class name
# as a string (TYPE_STRING "com.android.systemui.plugins.qs.QS"). The public
# resource ids stay pinned through the usual public.xml path.
#
# AGENTS.md's whole-class relocation rules forbid changing an already stable
# image, so this only writes when a decoded layout actually references one of
# the two attributes and the decoded tree lacks a definition for it. Donors
# that ship the definitions (or never reference them) keep their decoded tree
# untouched, byte-for-byte identical to the stock decode.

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