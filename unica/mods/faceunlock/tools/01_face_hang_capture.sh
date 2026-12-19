#!/system/bin/sh
# 面部识别"点击后卡住"诊断日志采集（MT Manager -> 终端 -> 以 root 执行）
# 流程：
#   1) 运行本脚本（后台开始记录 logcat）
#   2) 在倒计时内去复现：设置 -> 生物识别与安全 -> 面部识别 -> 添加/注册面部，
#      让它卡住，不要退出；卡住后回终端按回车（或等 120 秒自动继续）
#   3) 自动打出 /sdcard/FaceHang-<时间戳>.tar.gz，用 MT Manager 复制出来上传
#
# 产物包含：全量 logcat、crash 段、events、dumpsys biometric、进程表、
#          前台 Activity、avc denial、SELinux 状态、/data/anr 目录与 traces。

OUT=/sdcard/FaceHang
TS=$(date +%Y%m%d-%H%M%S)
RUN=$OUT/run_$TS
mkdir -p $RUN

echo "========================================================"
echo " 1/4 已开始后台记录 logcat"
echo " 2/4 现在去复现：设置 -> 生物识别与安全 -> 面部识别"
echo "     点击 [添加/注册面部]，让它卡住，不要退出"
echo " 3/4 卡住后回本终端按 回车 结束等待（最多 120 秒）"
echo " 4/4 采集完毕自动生成 /sdcard/FaceHang-$TS.tar.gz"
echo "========================================================"

logcat -c 2>/dev/null
logcat -v threadtime > $RUN/main_live.log 2>&1 &
LP=$!

if [ -t 0 ]; then
    read -t 120 dummy 2>/dev/null
    if [ $? -ne 0 ]; then
        echo "(等待超时，自动开始采集)"
    else
        echo "(收到回车，开始采集)"
    fi
else
    echo "(终端非交互，等待 120 秒...)"
    sleep 120
fi

echo "==> 2/5 采集 logcat"
logcat -d -v threadtime > $RUN/full.log 2>&1
logcat -d -v threadtime -b crash > $RUN/crash.log 2>&1
logcat -d -v threadtime -b events > $RUN/events.log 2>&1

echo "==> 3/5 采集系统状态"
dumpsys biometric > $RUN/dumpsys_biometric.txt 2>&1
dumpsys activity top > $RUN/activity_top.txt 2>&1
dumpsys package com.samsung.android.bio.face > $RUN/pkg_bioface.txt 2>&1
ps -A > $RUN/ps_all.txt 2>&1
ps -A | grep -iE 'bio|face|faced' > $RUN/face_ps.txt 2>&1
dmesg 2>/dev/null | grep -iE 'avc: denied|audit' > $RUN/avc_denials.txt 2>&1
getenforce > $RUN/selinux.txt 2>&1

echo "==> 4/5 采集 ANR"
ls -l /data/anr/ > $RUN/anr_dir.txt 2>&1
cat /data/anr/traces.txt > $RUN/anr_traces.txt 2>&1

kill $LP 2>/dev/null

echo "==> 5/5 打包"
cd /sdcard
tar czf FaceHang-$TS.tar.gz FaceHang/run_$TS 2>/dev/null
echo "完成：/sdcard/FaceHang-$TS.tar.gz"
ls -l /sdcard/FaceHang-$TS.tar.gz