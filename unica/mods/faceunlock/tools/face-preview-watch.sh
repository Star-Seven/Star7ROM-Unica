#!/system/bin/sh
# Sample the enrollment preview window and SurfaceFlinger layer while the
# enrollment UI is on screen. Start this first, then start enrollment and keep
# the face away from the camera so progress stays below 100%. Stop with Ctrl-C.
#
# Usage: sh face-preview-watch.sh [/sdcard/face-preview-watch.txt]

OUT=${1:-/sdcard/face-preview-watch.txt}
echo "writing $OUT" >&2
: > "$OUT"

i=0
while [ "$i" -lt 60 ]; do
    {
        echo "===== sample $i $(date) ====="
        echo "--- window (media/enroll) ---"
        dumpsys window windows 2>&1 |
            grep -iE -A25 'ty=APPLICATION_MEDIA|ty=1001|BioFace|bio\.face|FaceEnroll|mObscured' |
            head -160
        echo "--- SurfaceFlinger list ---"
        dumpsys SurfaceFlinger --list 2>&1 |
            grep -iE 'VRI-|face|media|TextureView' |
            head -80
        echo "--- face logs ---"
        logcat -d -b main -b system -t 300 2>/dev/null |
            grep -iE 'SemBioFaceViewManager|SemBioFaceService|FaceDisplayManager|setPreviewTarget|setEnrollLayout|onSurfaceTextureAvailable|renderFrame|onPreviewFrame' |
            tail -80
    } >> "$OUT"
    i=$((i + 1))
    sleep 1
done

echo "done: $OUT" >&2
