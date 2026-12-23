# China-market wallpaper-editor providers. The global One UI 9.5 donor does not
# carry them. Device-verified on d2xks: staging musewallpaper restores the
# "使用AI进行创作" group (文生图/创意工作室) in 壁纸和风格→更换壁纸; the 天气壁纸
# entry still awaits its own provider package from the same China firmware.
#
# Stage each provider as prebuilts/samsung/cn_wallpaper/system/priv-app/<pkg>/
#   <pkg>/<pkg>.apk
# and it is installed as a privileged system app here (original Samsung
# signature kept, like china-apks). The build only warns when nothing is
# staged. MuseWallpaper's privapp-permission file already ships in the CHC set
# via unica/mods/china-apks, so no permission file is needed here.
CN_WP_TREE="$SRC_DIR/prebuilts/samsung/cn_wallpaper/system/priv-app"

if [ ! -d "$CN_WP_TREE" ]; then
    LOGW "- China wallpaper providers not staged (missing $CN_WP_TREE)"
    return 0
fi

LOG_STEP_IN "- Installing China wallpaper-editor providers"
count=0
while IFS= read -r appdir; do
    APP="$(basename "$appdir")"
    if [ ! -f "$appdir/$APP.apk" ]; then
        LOGW "- $APP has no $APP.apk; skipping"
        continue
    fi
    DELETE_FROM_WORK_DIR "system" "system/priv-app/$APP"
    ADD_TO_WORK_DIR "cn_wallpaper" "system" "system/priv-app/$APP"
    LOG "- Installed wallpaper provider: $APP"
    count=$((count+1))
done < <(find "$CN_WP_TREE" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort)

if [ "$count" -eq 0 ]; then
    LOGW "- No wallpaper provider APKs found under $CN_WP_TREE"
fi
unset CN_WP_TREE APP appdir count
LOG_STEP_OUT