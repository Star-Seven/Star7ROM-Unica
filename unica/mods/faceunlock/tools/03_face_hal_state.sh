#!/system/bin/sh
# 面部 HAL 会话卡死定位（MT Manager -> 终端 -> 以 root 执行）
# 在"点击面部识别卡住"的状态下运行；不用预先抓包，卡着直接跑即可。
# 产出 /sdcard/FaceHAL-<ts>.tar.gz，包含 system_server 全线程栈（关键）。
OUT=/sdcard/FaceHAL
TS=$(date +%Y%m%d-%H%M%S)
mkdir -p $OUT

echo "==> 1/6 服务注册情况(face/bio/seh)"
{
    echo "## dumpsys -l"
    dumpsys -l 2>/dev/null | grep -iE 'face|bio|seh'
    echo "## service list"
    service list 2>/dev/null | grep -iE 'face|bio|seh'
    echo "## lshal --list"
    lshal --list 2>/dev/null | grep -iE 'face|seh'
    echo "## lshal -l"
    lshal -l 2>/dev/null | grep -iE 'face|seh'
} > $OUT/services_$TS.txt 2>&1

echo "==> 2/6 dumpsys biometric"
dumpsys biometric > $OUT/biometric_$TS.txt 2>&1

echo "==> 3/6 包/进程/属性"
dumpsys package com.samsung.faceservice > $OUT/pkg_faceservice_$TS.txt 2>&1
ps -A | grep -iE 'faced|face|bio' > $OUT/ps_$TS.txt 2>&1
getprop | grep -iE 'init\.svc\.faced' > $OUT/props_$TS.txt 2>&1

echo "==> 4/6 抓 system_server 全线程栈（约 6 秒）"
SP=$(pidof system_server)
kill -3 $SP
sleep 6
cat /data/anr/traces.txt > $OUT/ss_traces_$TS.txt 2>&1

echo "==> 5/6 提取 face 相关栈"
grep -nE -B2 -A30 'FaceProvider|FaceGenerate|FaceScheduler|HidlToAidl|BioFaceHidlAdapter|ISehBiometrics|HalSessionManager|SemFaceManager|FaceService:|\bfaced\b' $OUT/ss_traces_$TS.txt > $OUT/face_stacks_$TS.txt 2>&1

echo "==> 6/6 打包"
cd /sdcard
tar czf FaceHAL-$TS.tar.gz FaceHAL 2>/dev/null
echo "完成: /sdcard/FaceHAL-$TS.tar.gz"
ls -l /sdcard/FaceHAL-$TS.tar.gz