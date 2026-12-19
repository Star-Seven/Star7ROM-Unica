#!/system/bin/sh
# All-in-one root diagnostic for the face unlock stack. Run once on the device:
#   adb push tools/face-crash.sh /data/local/tmp/
#   adb shell su -c "sh /data/local/tmp/face-crash.sh"
#   adb pull /sdcard/face-crash.txt /sdcard/face-unlock.txt ./
# One adb session does the whole job (USB drops cannot split the evidence):
#   1. snapshots WHY the face daemon is down (faced domain, manual exec,
#      kmsg AVCs, init restart reason, tombstone) into face-crash.txt,
#   2. clears logcat,
#   3. pauses so you can reproduce the problem on the phone (enroll attempt,
#      lock-screen unlock search),
#   4. dumps the full fresh logcat of that attempt into face-unlock.txt.
OUT=/sdcard/face-crash.txt
UNLOCK=/sdcard/face-unlock.txt
: > "$OUT" 2>/dev/null || OUT=/sdcard/face-crash.txt
: > "$UNLOCK" 2>/dev/null || UNLOCK=/sdcard/face-unlock.txt
run() { echo "## $*"; sh -c "$*" 2>&1; echo; }

{
echo "[domain present?]"
run "runcon u:r:faced:s0 /system/bin/true; echo runcon_exit=\$?"
run "ls -dZ /system/bin/faced /system/bin/faced_real"
run "getenforce"

echo "[init/kernel view - most important]"
run "getprop init.svc.faced"
run "dmesg | grep -aiE 'faced|avc:|audit|selinux|SELinux' | tail -200"
run "logcat -d -b all | grep -aiE 'faced|updatable_crashing|init.*service' | tail -200"

echo "[native crash artifacts]"
run "ls -lt /data/tombstones/ 2>/dev/null"
run "for t in /data/tombstones/tombstone_00 /data/tombstones/tombstone_01; do [ -f \"\$t\" ] && head -60 \"\$t\"; done"
run "logcat -d -b crash | tail -80"

echo "[manual exec of the launcher (timeboxed)]"
run "timeout 6 /system/bin/faced; echo wrapper_exit=\$?"
run "logcat -d -b all | grep -aiE 'faced' | tail -40"

echo "[sanity: is a second faced binary already installed from another source?]"
run "find /system /vendor -name '*face*' -o -name '*faced*' 2>/dev/null | head -40"
} 2>&1 | tee "$OUT"

# Clean slate for the reproduction attempt below: the diagnostic sections above
# already dumped what was in the buffer, so clearing only trims the next file.
logcat -c 2>/dev/null

echo
echo ">>> 现在请到手机上进行复现操作:"
echo ">>>   1) 锁屏,然后试一次面部解锁(留意黑屏/提示);"
echo ">>>   2) 到 设置>生物识别和安全>面部识别 试一次录入(留意预览)。"
echo ">>> 操作完回到这里按回车,脚本会把这次尝试的完整 logcat 存下来。"
read REPLY 2>/dev/null

logcat -d -b all > "$UNLOCK" 2>/dev/null
echo
echo "saved: $OUT"
echo "saved: $UNLOCK"