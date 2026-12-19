#!/system/bin/sh
# 确认 bio.face 引擎 app 与 HAL 是否就绪（MT Manager -> 终端 -> 以 root 执行）
# 卡住状态下直接跑；不用预先抓包。产出 /sdcard/FaceEngine-<ts>.tar.gz
OUT=/sdcard/FaceEngine
TS=$(date +%Y%m%d-%H%M%S)
mkdir -p $OUT

echo "==> 1/6 引擎 app 是否安装/启用"
pm list packages 2>/dev/null | grep -iE 'face|bio' > $OUT/pm_list_$TS.txt
pm path com.samsung.android.bio.face.service > $OUT/pm_path_$TS.txt 2>&1
dumpsys package com.samsung.android.bio.face.service > $OUT/pkg_engine_$TS.txt 2>&1
{ echo "## service resolver"; grep -iA12 'Service Resolver Table' $OUT/pkg_engine_$TS.txt | head -40; \
  echo "## enabled"; grep -iE 'enabled=|stopped=|versionCode' $OUT/pkg_engine_$TS.txt | head -10; } > $OUT/engine_summary_$TS.txt 2>&1

echo "==> 2/6 显式启动 FaceService 看结果"
cmd activity start-service -n com.samsung.android.bio.face.service/.FaceService > $OUT/start_service_$TS.txt 2>&1
sleep 4
ps -A | grep -iE 'bio|face|faced' > $OUT/ps_after_$TS.txt 2>&1

echo "==> 3/6 adapter/HAL 相关最近日志"
logcat -d -v threadtime 2>/dev/null | grep -aiE 'BioFaceHidlAdapter|bio\.face\.service|samsung\.face|ISehBiometrics|getIBiometricsFace|FaceServiceConnection' | tail -150 > $OUT/hal_log_$TS.txt 2>&1
logcat -d -b crash -v threadtime 2>/dev/null | tail -100 > $OUT/crash_$TS.txt 2>&1

echo "==> 4/6 vendor face HAL 是否存在/在跑"
ls -lZ /vendor/bin/hw/ 2>/dev/null | grep -iE 'face' > $OUT/vendor_hw_$TS.txt 2>&1
ls -lZ /vendor/etc/init/face* /vendor/etc/vintf/manifest/face* 2>/dev/null > $OUT/vendor_face_$TS.txt 2>&1
getprop | grep -iE 'init\.svc\.(faced|face)' > $OUT/props_$TS.txt 2>&1
lshal --list 2>/dev/null | grep -iE 'face|seh' > $OUT/lshal_$TS.txt 2>&1

echo "==> 5/6 再一次尝试 system_server 栈(不同位置)"
SP=$(pidof system_server)
kill -3 $SP 2>&1
sleep 8
ls -la /data/anr/ > $OUT/anr_dir_$TS.txt 2>&1
cat /data/anr/traces.txt > $OUT/ss_traces_$TS.txt 2>&1
find /data/anr -type f -name 'trace*' 2>/dev/null >> $OUT/anr_dir_$TS.txt

echo "==> 6/6 打包"
cd /sdcard
tar czf FaceEngine-$TS.tar.gz FaceEngine 2>/dev/null
echo "完成: /sdcard/FaceEngine-$TS.tar.gz"
ls -l /sdcard/FaceEngine-$TS.tar.gz