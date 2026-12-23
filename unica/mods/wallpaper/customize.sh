# The donor ships six "Infinity" video wallpapers as HEVC Main10 (10-bit) clips.
# Exynos 9825 has no 10-bit HEVC hardware decoder, so they render black, and at
# ~128MB each they make wallpaper-res.apk ~853MB. Swap them for the checked-in
# H.264 8-bit 1440x3120 90fps GOP-10, no-B-frame clips (same frame timeline, so
# resources_info.json is untouched) and re-sign with the platform key. The APK
# is modified at the ZIP level and is deliberately not run through apktool
# (KEEP_SIGNED_APKS_STOCK keeps it stock), so it is re-signed here.
WALLPAPER_APK="$WORK_DIR/system/system/priv-app/wallpaper-res/wallpaper-res.apk"

if [ ! -f "$WALLPAPER_APK" ]; then
    LOGW "- wallpaper-res.apk not found; skipping video re-encode"
    return 0
fi

if ! python3 -c "import sys,zipfile; sys.exit(0 if 'res/raw/video_001.mp4' in zipfile.ZipFile(sys.argv[1]).namelist() else 1)" "$WALLPAPER_APK"; then
    LOGW "- no Infinity video clips in wallpaper-res.apk; skipping"
    return 0
fi

# InfinityWallpaper gives each seek 200 ms, so the clips need a short GOP and
# no B frames (decoder reordering can exceed the budget and leave the wallpaper
# black). With ffmpeg present the build re-encodes the clips straight from the
# APK's HEVC Main10 originals to HEVC Main10 at Level 5.2 (10-bit kept, so no
# 8-bit banding; the donor clips declare Level 5.1 but 1440x3120@90 is 404 MP/s
# > Level 5.1's 267 MP/s, an invalid level the decoder rejects -> black; Level
# 5.2 is valid and the Exynos 9825 decodes Main10 in hardware). Still no B
# frames / GOP 10 so the seek budget holds. Falls back to H.264 8-bit
# (crf 14 / refs 4 / preset slow) when the build ffmpeg lacks libx265;
# set WALLPAPER_SKIP_ENCODE=1 or omit ffmpeg to fall back to the checked-in
# clips. WALLPAPER_GOP is an optional override for experiments; when set, ffmpeg
# re-encodes the selected VIDEO_DIR clips with that GOP at the same quality.
VIDEO_DIR="$MODPATH/videos"
WP_ENCODE_HEVC=0
if command -v ffmpeg > /dev/null && ffmpeg -hide_banner -encoders 2>/dev/null | grep -q libx265; then
    WP_ENCODE_HEVC=1
fi
# $1=in $2=out $3=gop
wp_encode()
{
    if [ "$WP_ENCODE_HEVC" = "1" ]; then
        EVAL "ffmpeg -nostdin -y -v error -i \"$1\" -c:v libx265 -pix_fmt yuv420p10le -crf 16 -x265-params \"bframes=0:keyint=$3:min-keyint=$3:scenecut=0:level=5.2\" -an -tag:v hvc1 -movflags +faststart \"$2\""
    else
        EVAL "ffmpeg -nostdin -y -v error -i \"$1\" -c:v libx264 -pix_fmt yuv420p -crf 14 -g $3 -keyint_min $3 -sc_threshold 0 -bf 0 -refs 4 -preset slow -an -movflags +faststart \"$2\""
    fi
}
ENCODE_VIDEO_DIR=""
if [ "${WALLPAPER_SKIP_ENCODE:-0}" != "1" ]; then
    if command -v ffmpeg > /dev/null; then
        mkdir -p "$TMP_DIR"
        ENCODE_VIDEO_DIR="$(mktemp -d "$TMP_DIR/wallpaper-encode.XXXXXX")"
        LOG "- Re-encoding Infinity clips from the HEVC originals at higher quality"
        python3 - "$WALLPAPER_APK" "$ENCODE_VIDEO_DIR" <<'PY'
import sys, zipfile
apk, out = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(apk) as z:
    for n in z.namelist():
        if n.startswith("res/raw/video_") and n.endswith(".mp4"):
            open(f"{out}/{n.rsplit('/', 1)[1]}", "wb").write(z.read(n))
PY
        # The re-encode is deterministic for a given donor wallpaper-res.apk,
        # so cache it content-addressed: key = hash of the six source clips +
        # encoder identity + parameter string. A rebuild with the same donor
        # skips the slow ffmpeg pass entirely and just replays the clips.
        WP_CACHE_ROOT="${WALLPAPER_CACHE_DIR:-$OUT_DIR/.wallpaper-video-cache}"
        WP_PARAMS="hevc-m10-crf16-gop10-bf0-lv5.2-2026"
        WP_SRC_HASH="$(cat "$ENCODE_VIDEO_DIR"/video_00*.mp4 | sha256sum | awk '{print $1}')"
        WP_CACHE_KEY="$(printf '%s|%s|%s' "$WP_SRC_HASH" "$WP_PARAMS" "$(ffmpeg -version 2>/dev/null | head -1)")"
        WP_CACHE_DIR="$WP_CACHE_ROOT/$(printf '%s' "$WP_CACHE_KEY" | sha256sum | awk '{print $1}')"
        WP_CACHED=false
        if [ "$(cat "$WP_CACHE_DIR/meta" 2> /dev/null)" = "$WP_CACHE_KEY" ]; then
            WP_MISSING=false
            for i in 1 2 3 4 5 6; do
                [ -f "$WP_CACHE_DIR/video_00$i.mp4" ] || WP_MISSING=true
            done
            if ! $WP_MISSING; then
                cp -f "$WP_CACHE_DIR"/video_00*.mp4 "$ENCODE_VIDEO_DIR"/
                WP_CACHED=true
                LOG "- Reusing cached Infinity video re-encode (source clips unchanged)"
            fi
        fi
        if ! $WP_CACHED; then
            for f in "$ENCODE_VIDEO_DIR"/*.mp4; do
                wp_encode "$f" "$f.tmp.mp4" 10 || return 1
                mv -f "$f.tmp.mp4" "$f"
            done
            mkdir -p "$WP_CACHE_DIR"
            cp -f "$ENCODE_VIDEO_DIR"/video_00*.mp4 "$WP_CACHE_DIR"/
            printf '%s' "$WP_CACHE_KEY" > "$WP_CACHE_DIR/meta"
        fi
        unset WP_CACHE_ROOT WP_PARAMS WP_SRC_HASH WP_CACHE_KEY WP_CACHE_DIR WP_CACHED WP_MISSING
        VIDEO_DIR="$ENCODE_VIDEO_DIR"
    else
        LOGW "- ffmpeg not found; using the checked-in Infinity clips"
    fi
fi
SEEK_VIDEO_DIR=""
if [ -n "${WALLPAPER_GOP:-}" ]; then
    if ! command -v ffmpeg > /dev/null; then
        ABORT "WALLPAPER_GOP=${WALLPAPER_GOP} requires ffmpeg"
        return 1
    fi
    mkdir -p "$TMP_DIR"
    SEEK_VIDEO_DIR="$(mktemp -d "$TMP_DIR/wallpaper-seek.XXXXXX")"
    LOG "- Re-encoding Infinity clips with a ${WALLPAPER_GOP}-frame GOP for fast seek"
    for f in "$VIDEO_DIR/"*.mp4; do
        wp_encode "$f" "$SEEK_VIDEO_DIR/$(basename "$f")" "$WALLPAPER_GOP" || return 1
    done
    VIDEO_DIR="$SEEK_VIDEO_DIR"
fi

# A long GOP makes the 200 ms seek time out and leaves the wallpaper black, so
# fail the build instead of shipping it. ffprobe is optional; the checked-in
# clips are GOP 10.
if command -v ffprobe > /dev/null; then
    for f in "$VIDEO_DIR"/*.mp4; do
        AVG_GOP="$(ffprobe -v error -select_streams v:0 -show_entries frame=key_frame -of csv=p=0 "$f" \
            | awk -F, '{n++; if ($1 == 1) k++} END {if (k) printf "%.1f", n / k; else print 0}')"
        case "$AVG_GOP" in
            ''|*[!0-9.]*)
                ABORT "could not read the GOP from $(basename "$f")"
                return 1
                ;;
        esac
        if awk -v gop="$AVG_GOP" 'BEGIN { exit !(gop > 12) }'; then
            ABORT "Infinity clip $(basename "$f") has GOP ${AVG_GOP}; InfinityWallpaper's 200 ms seek will time out"
            return 1
        fi
        HAS_B_FRAMES="$(ffprobe -v error -select_streams v:0 -show_entries stream=has_b_frames -of csv=p=0 "$f")"
        if [ "$HAS_B_FRAMES" != "0" ]; then
            ABORT "Infinity clip $(basename "$f") has B frames; decoder reordering can exceed the 200 ms seek budget"
            return 1
        fi
    done
else
    LOG "- ffprobe not found; using the checked-in, pre-validated Infinity clips"
fi

LOG "- Replacing Infinity video wallpapers with the seek-friendly HEVC Main10 Level-5.2 clips"
EVAL "python3 \"$MODPATH/replace_videos.py\" \"$WALLPAPER_APK\" \"$VIDEO_DIR\"" || return 1
[ -n "$SEEK_VIDEO_DIR" ] && rm -rf "$SEEK_VIDEO_DIR"
[ -n "$ENCODE_VIDEO_DIR" ] && rm -rf "$ENCODE_VIDEO_DIR"

CERT_PREFIX="aosp"
$ROM_IS_OFFICIAL && CERT_PREFIX="star7"

LOG "- Signing wallpaper-res.apk"
EVAL "zipalign -p 4 \"$WALLPAPER_APK\" \"$WALLPAPER_APK.aligned\"" || return 1
EVAL "signapk \"$SRC_DIR/security/${CERT_PREFIX}_platform.x509.pem\" \"$SRC_DIR/security/${CERT_PREFIX}_platform.pk8\" \"$WALLPAPER_APK.aligned\" \"$WALLPAPER_APK.signed\"" || return 1
mv -f "$WALLPAPER_APK.signed" "$WALLPAPER_APK"
rm -f "$WALLPAPER_APK.aligned"

unset WALLPAPER_APK CERT_PREFIX VIDEO_DIR SEEK_VIDEO_DIR ENCODE_VIDEO_DIR WALLPAPER_GOP WALLPAPER_SKIP_ENCODE HAS_B_FRAMES
