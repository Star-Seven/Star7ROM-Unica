#!/system/bin/sh
# 面部识别卡住 30 秒快速自查（MT Manager -> 终端 -> 以 root 执行）
# 先跑这个，结果回我即可锁定大方向；再决定要不要抓完整日志。

echo "==== bio.face 进程 pid ===="
pidof com.samsung.android.bio.face
echo "(空 = 服务 app 没起来，重点查它为什么挂)"

echo
echo "==== face/bio 相关进程 ===="
ps -A | grep -iE 'bio|face|faced'

echo
echo "==== 最近 crash 段尾部 60 行 ===="
logcat -d -b crash -v threadtime | tail -60

echo
echo "==== 最近 face/enroll/bio 关键字 100 行 ===="
logcat -d -v threadtime | grep -iE 'bioface|bio\.face|SemFace|FaceAuthenticator|FaceProvider|SehBioFace|enroll|HidlToAidl|ISehBiometrics' | tail -100