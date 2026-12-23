SKIPUNZIP=1

# China (CHC) APK set. The blobs live in prebuilts/samsung/s9480zcx so the
# updater can refresh them independently of the module. SKIPUNZIP so
# apply_modules.sh does not blind-copy the tree: HoneyBoard.apk ships split
# (90 MB parts) and must go through ADD_TO_WORK_DIR, which reassembles
# "<file>.000"/"<file>.001" into "<file>".
CHINA_ROOT="$SRC_DIR/prebuilts/samsung/s9480zcx"
CHINA_TREE="$CHINA_ROOT/system"

# Swap the Google compressed permission apex for the Samsung China one. Prefer
# the kitchen-repacked controller when present; the stock CHC capex is A16-era
# and can crash SafetyCenter on the A17 base.
CHN_CAPEX="system/apex/com.samsung.android.permission.chn.capex"
CHN_CAPEX_PATCHED="system/apex/com.samsung.android.permission.chn.patched.capex"
CAPEX=""
if [ -f "$CHINA_ROOT/$CHN_CAPEX_PATCHED" ]; then
    CAPEX="$CHN_CAPEX_PATCHED"
elif [ -f "$CHINA_ROOT/$CHN_CAPEX" ]; then
    CAPEX="$CHN_CAPEX"
fi
if [ -n "$CAPEX" ]; then
    LOG "- Installing the China (CHC) permission apex ($CAPEX)"
    DELETE_FROM_WORK_DIR "system" "system/apex/com.google.android.permission_compressed.apex"
    ADD_TO_WORK_DIR "s9480zcx" "system" "$CAPEX" 0 0 644 "u:object_r:system_file:s0"
else
    LOGW "China permission apex not supplied ($CHN_CAPEX); keeping the Google apex"
fi
unset CAPEX

LOG "- Installing China (CHC) APKs from prebuilts/samsung/s9480zcx"

# One UI 9.5 has no CHC launcher update yet. The CHC TouchWizHome_2017 is an
# older launcher and black-screens after first boot on the 9.5 framework, so
# keep the target's stock launcher on 9.5 while still installing the rest of
# the CHC app set.
KEEP_TOUCHWIZ_STOCK=false
if [ "${BUILD_ONEUI_95:-false}" = "true" ]; then
    KEEP_TOUCHWIZ_STOCK=true
fi

# The Fold8 9.0 CHC SecMediaProvider is not used on One UI 9.5: Beta3's
# ShareLive/trash stack expects the A17 cloud columns that only the donor
# 9.5 provider exposes, and shipping the 9.0 build for it introduced the
# "no such column: cloud.cloud_server_id" send failure. Keep the donor
# provider in the work dir so the media stack stays 9.5-native.
SKIP_SEC_MEDIA_PROVIDER=true

while IFS= read -r dir; do
    if [ "$KEEP_TOUCHWIZ_STOCK" = "true" ] && [ "$(basename "$dir")" = "TouchWizHome_2017" ]; then
        LOG "- Keeping stock TouchWizHome_2017 on One UI 9.5"
        continue
    fi
    if [ "$SKIP_SEC_MEDIA_PROVIDER" = "true" ] && [ "$(basename "$dir")" = "SecMediaProvider" ]; then
        LOG "- Skipping the Fold8 9.0 China SecMediaProvider (keeping the 9.5 donor provider)"
        continue
    fi
    if [ "$(basename "$dir")" = "RubinVersion38" ] || [ "$(basename "$dir")" = "RubinVersion39" ]; then
        # CHC Modes & Routines is installed by the generation-gated block below.
        continue
    fi
    ADD_TO_WORK_DIR "s9480zcx" "system" "system/${dir#"$CHINA_TREE/"}" 0 0 755 "u:object_r:system_file:s0"
done < <(find "$CHINA_TREE/app" "$CHINA_TREE/priv-app" \
    -mindepth 1 -maxdepth 1 -type d ! -name HoneyBoard | sort)

# CHC Modes & Routines (com.samsung.android.rubin.app, internal name "Rubin").
# The Modes & Routines "个性化服务" screen talks to Samsung's Runestone ATS;
# the international donor build points at the global endpoint
# (ats.di.runestone.samsung.com), which for a China Samsung account returns
# USER_NOT_ENABLE_ALTERNATIVE_UI_SWITCH (surfaced as a misleading "please check
# your network" toast). Swapping in the 国行 Rubin (which routes to the China
# endpoint / account provisioning) is what fixes it.
# The APK directory mirrors the file name (system/priv-app/RubinVersion3x/):
#   One UI 9.0 -> RubinVersion38/RubinVersion38.apk   (SM-S9480 CHC 9.0 dump)
#   One UI 9.5 -> RubinVersion39/RubinVersion39.apk preferred; until a 9.5-era
#                 CHC 39 exists, the CHC 38 drops straight into 9.5 (verified on
#                 device by the maintainer) and is used instead.
# Drop the matching file under prebuilts/samsung/s9480zcx. The block stays
# inert (with a warning) until a file is present, so a missing blob never
# breaks an unrelated build.
RUBIN_DIR=""
if [ "${BUILD_ONEUI_95:-false}" = "true" ]; then
    if [ -f "$CHINA_ROOT/system/priv-app/RubinVersion39/RubinVersion39.apk" ]; then
        RUBIN_DIR="RubinVersion39"
    elif [ -f "$CHINA_ROOT/system/priv-app/RubinVersion38/RubinVersion38.apk" ]; then
        RUBIN_DIR="RubinVersion38"
    fi
else
    if [ -f "$CHINA_ROOT/system/priv-app/RubinVersion38/RubinVersion38.apk" ]; then
        RUBIN_DIR="RubinVersion38"
    fi
fi
if [ -n "$RUBIN_DIR" ]; then
    # Remove the base (international) Modes & Routines and any stale oat for
    # every plausible layout; DELETE_FROM_WORK_DIR warns on missing paths.
    for base in ModesMHS RubinVersion38 RubinVersion39; do
        DELETE_FROM_WORK_DIR "system" "system/priv-app/$base"
        DELETE_FROM_WORK_DIR "system" "system/priv-app/$base/oat"
    done
    LOG "- Installing the CHC Modes & Routines ($RUBIN_DIR)"
    ADD_TO_WORK_DIR "s9480zcx" "system" "system/priv-app/$RUBIN_DIR" 0 0 755 "u:object_r:system_file:s0"
else
    LOGW "CHC Modes & Routines not supplied (drop RubinVersion38/39.apk under prebuilts/samsung/s9480zcx/system/priv-app/RubinVersion3[89]/); keeping the base intl app"
fi
unset RUBIN_DIR

# Split packages (>=100 MiB) are staged by the dir copy above as
# "<file>.000"/".00N" parts, but ADD_TO_WORK_DIR's per-file label pass skips
# "*.apk.0*", so e2fsdroid would have no SELinux label for the parts and the
# image build aborts. Reassemble each split package into its single .apk in the
# work dir (like HoneyBoard below) and register its fs_config/file_context
# entries.
while IFS= read -r base; do
    if compgen -G "$base".0* > /dev/null; then
        LOG "- Reassembling ${base#"$WORK_DIR/"}"
        EVAL "cat \"$base\".* > \"$base\"" || exit 1
        rm -f "$base".0*
        rel="${base#"$WORK_DIR/"}"
        rel="${rel//system\/system\//system/}"
        if ! grep -q -F "$rel " "$WORK_DIR/configs/fs_config-system" 2>/dev/null; then
            echo "$rel 0 0 644 capabilities=0x0" >> "$WORK_DIR/configs/fs_config-system"
        fi
        if ! grep -q -F "/$(_HANDLE_SPECIAL_CHARS "$rel") " "$WORK_DIR/configs/file_context-system" 2>/dev/null; then
            echo "/$(_HANDLE_SPECIAL_CHARS "$rel") u:object_r:system_file:s0" >> "$WORK_DIR/configs/file_context-system"
        fi
    fi
done < <(find "$WORK_DIR/system/system/app" "$WORK_DIR/system/system/priv-app" \
    -maxdepth 2 -type f -name '*.apk.0*' 2>/dev/null | sed -E 's/\.[0-9]+$//' | sort -u)

while IFS= read -r f; do
    ADD_TO_WORK_DIR "s9480zcx" "system" "system/${f#"$CHINA_TREE/"}" 0 0 644 "u:object_r:system_file:s0"
done < <(find "$CHINA_TREE/etc" -type f | sort)

ADD_TO_WORK_DIR "s9480zcx" "system" "system/app/HoneyBoard/HoneyBoard.apk" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "s9480zcx" "system" "system/app/HoneyBoard/HoneyBoard.apk.prof" 0 0 644 "u:object_r:system_file:s0"

# Drop stale precompiled odex for the China apps. An oat compiled against the
# previous APK survives an update and keeps the old code running (or the home
# screen black) even after a fixed APK is swapped in, so it must never ship.
while IFS= read -r sub; do
    while IFS= read -r app; do
        if [ "$KEEP_TOUCHWIZ_STOCK" = "true" ] && [ "$app" = "TouchWizHome_2017" ]; then
            continue
        fi
        # SecMediaProvider is the donor's now; never drop its oat or its dex.
        if [ "$SKIP_SEC_MEDIA_PROVIDER" = "true" ] && [ "$app" = "SecMediaProvider" ]; then
            continue
        fi
        # RubinVersion38/39 are handled by the generation-gated Rubin block; the
        # base layout (ModesMHS / RubinVersion3x) is already cleaned there.
        if [ "$app" = "RubinVersion38" ] || [ "$app" = "RubinVersion39" ]; then
            continue
        fi
        [ -d "$WORK_DIR/system/system/$sub/$app/oat" ] \
            && DELETE_FROM_WORK_DIR "system" "system/$sub/$app/oat" || :
    done < <(find "$CHINA_TREE/$sub" -mindepth 1 -maxdepth 1 -type d -printf '%P\n' | sort)
done <<< $'app\npriv-app'

# With the 9.5 donor provider in place, StoryService's analyze_info.image_*
# projections resolve natively (AnalyzeInfo table carries the columns), so the
# old 9.0-provider redirect to files.* is gone. SmartManagerCN (sm_cn) still
# projects scene_name from content://secmedia/cmh/scene, which the donor 9.5
# CMH schema does not expose; that needs a query compatibility patch on sm_cn
# and is tracked separately (CHINA_VARIANT_PLAN.md).

unset KEEP_TOUCHWIZ_STOCK
unset SKIP_SEC_MEDIA_PROVIDER
