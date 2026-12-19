"""Replace the Infinity video clips inside wallpaper-res.apk in place.

The donor clips are HEVC Main10 (10-bit) 1440x3120 90fps but declare Level 5.1,
which is invalid at that throughput (404 MP/s > 267 MP/s), so Exynos 9825 rejects
them and the "interactive" video wallpapers render black. customize.sh re-encodes
them to HEVC Main10 at Level 5.2 (10-bit kept) when ffmpeg is present; the
pre-encoded <videos> fallback clips are H.264 8-bit, same resolution and 90fps,
with a 10-frame GOP and no B frames, so resources_info.json keeps its frame
timeline and InfinityWallpaper's 200 ms seek completes without decoder reordering.

This rewrites the ZIP at the file level only (no resource table change), so the
package keeps every other entry byte-identical. The caller re-signs the result.
"""

from __future__ import annotations

import os
import shutil
import sys
import zipfile

APK = sys.argv[1]
VIDEO_DIR = sys.argv[2]

REPLACEMENTS = {
    f"res/raw/video_00{i}.mp4": os.path.join(VIDEO_DIR, f"video_00{i}.mp4")
    for i in range(1, 7)
}

missing = [p for p in REPLACEMENTS.values() if not os.path.isfile(p)]
if missing:
    raise SystemExit(f"missing pre-encoded clip(s): {', '.join(missing)}")

tmp = APK + ".tmp"


def _is_signature_entry(name: str) -> bool:
    upper = name.upper()
    return upper.startswith("META-INF/") and (
        upper.endswith((".SF", ".RSA", ".DSA", ".EC")) or upper.endswith("MANIFEST.MF")
    )


replaced = 0
with zipfile.ZipFile(APK) as src, zipfile.ZipFile(tmp, "w") as dst:
    for info in src.infolist():
        if _is_signature_entry(info.filename):
            continue  # signapk writes a fresh signature afterwards
        if info.filename in REPLACEMENTS:
            with open(REPLACEMENTS[info.filename], "rb") as fh:
                data = fh.read()
            replaced += 1
        else:
            data = src.read(info.filename)
        dst.writestr(info, data)

if replaced != len(REPLACEMENTS):
    os.unlink(tmp)
    raise SystemExit(f"expected {len(REPLACEMENTS)} clips, replaced {replaced}")

shutil.move(tmp, APK)
print(f"replaced {replaced} video clips")
