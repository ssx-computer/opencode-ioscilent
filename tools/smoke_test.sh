#!/usr/bin/env bash
# 在 iOS 模拟器上安装并启动 App，判断它会不会一启动就退出，并把原因挖出来。
#
# 注意：这里用普通 launch（不 attach console）。
# `--console-pty` 在无终端环境里会因为 pty 断开连累 App 一起退出，产生假阳性。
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
[ -z "${DEVICE:-}" ] && { echo "没有可用的 iPhone 模拟器"; exit 1; }
echo "device=$DEVICE"

xcrun simctl boot "$DEVICE" 2>/dev/null || true
xcrun simctl bootstatus "$DEVICE" -b >/dev/null 2>&1 || true

echo "== 安装 =="
xcrun simctl uninstall "$DEVICE" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl install "$DEVICE" "$APP" || { echo "安装失败"; exit 1; }

echo "== 开日志流 =="
xcrun simctl spawn "$DEVICE" log stream --style compact --level debug \
  --predicate 'process == "OpenCodeMobile"' > sim.log 2>&1 &
LOG_PID=$!
sleep 3

echo "== 启动 =="
xcrun simctl launch --terminate-running-process "$DEVICE" "$BUNDLE_ID" > launch.log 2>&1
echo "launch_rc=$?"
cat launch.log

sleep 12
kill "$LOG_PID" 2>/dev/null || true
wait "$LOG_PID" 2>/dev/null || true

echo
echo "== 进程是否还活着 =="
if xcrun simctl spawn "$DEVICE" launchctl list 2>/dev/null | grep -q "$BUNDLE_ID"; then
  echo "ALIVE: 进程仍在运行"
  ALIVE=1
else
  echo "DEAD: 进程已退出（启动闪退）"
  ALIVE=0
fi

if [ "$ALIVE" = "0" ]; then
  echo
  echo "===== 系统日志 ====="
  xcrun simctl spawn "$DEVICE" log show --last 2m --style compact --info --debug \
    --predicate 'process == "OpenCodeMobile" OR eventMessage CONTAINS[c] "OpenCodeMobile"' \
    2>/dev/null | grep -viE "CFPrefs|assertion|RunningBoard" | tail -60

  echo
  echo "===== 崩溃报告 ====="
  found=""
  for dir in "$HOME/Library/Logs/DiagnosticReports" \
             "$HOME/Library/Developer/CoreSimulator/Devices/$DEVICE/data/Library/Logs/CrashReporter"; do
    latest=$(ls -t "$dir"/OpenCodeMobile* 2>/dev/null | head -1)
    if [ -n "$latest" ]; then
      echo "report: $latest"
      head -100 "$latest"
      found=1
      break
    fi
  done
  [ -z "$found" ] && echo "（无 .ips）"
  exit 1
fi

echo
echo "===== 启动日志（供参考）====="
tail -30 sim.log
exit 0
