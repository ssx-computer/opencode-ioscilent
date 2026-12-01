#!/usr/bin/env bash
# 在 iOS 模拟器上安装并启动 App，判断它会不会一启动就退出。
# 用于在 CI 里复现「启动闪退」，并抓出崩溃原因。
#
# 用法：tools/smoke_test.sh <path/to/OpenCodeMobile.app> [bundle-id]
set -uo pipefail

APP="${1:?需要 .app 路径}"
BUNDLE_ID="${2:-ai.opencode.mobile}"

echo "== 选择模拟器 =="
DEVICE=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
data = json.load(sys.stdin)["devices"]
best = None
for runtime, devices in data.items():
    if "iOS" not in runtime:
        continue
    for d in devices:
        if not d.get("isAvailable") or not d["name"].startswith("iPhone"):
            continue
        version = runtime.split(".")[-1]
        if best is None or version > best[0]:
            best = (version, d["udid"], d["name"])
if not best:
    sys.exit(1)
print(best[1])
')
if [ -z "${DEVICE:-}" ]; then
  echo "没有可用的 iPhone 模拟器"
  exit 1
fi
echo "device=$DEVICE"

xcrun simctl boot "$DEVICE" 2>/dev/null || true
xcrun simctl bootstatus "$DEVICE" -b || true

echo "== 安装 =="
xcrun simctl uninstall "$DEVICE" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl install "$DEVICE" "$APP" || { echo "安装失败"; exit 1; }

echo "== 启动（console 直连 25 秒）=="
xcrun simctl launch --console-pty "$DEVICE" "$BUNDLE_ID" > launch.log 2>&1 &
LAUNCH_PID=$!
sleep 25
kill "$LAUNCH_PID" 2>/dev/null || true
wait "$LAUNCH_PID" 2>/dev/null || true

echo "----- console output -----"
cat launch.log
echo "--------------------------"

echo "== 进程是否还活着 =="
if xcrun simctl spawn "$DEVICE" launchctl list 2>/dev/null | grep -q "$BUNDLE_ID"; then
  echo "ALIVE: 进程仍在运行"
  exit 0
fi

echo "DEAD: 进程已退出（启动闪退）"

echo "== 崩溃报告 =="
REPORT_DIR="$HOME/Library/Logs/DiagnosticReports"
LATEST=$(ls -t "$REPORT_DIR"/OpenCodeMobile*.ips 2>/dev/null | head -1)
if [ -n "$LATEST" ]; then
  echo "report: $LATEST"
  head -60 "$LATEST"
else
  echo "（没有 .ips，抓系统日志）"
  xcrun simctl spawn "$DEVICE" log show --last 2m --style compact \
    --predicate "processImagePath CONTAINS \"OpenCodeMobile\"" 2>/dev/null | tail -60
fi

exit 1
