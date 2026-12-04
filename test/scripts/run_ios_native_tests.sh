#!/usr/bin/env bash
# 运行 iOS 原生页面用例。
#
# 设备名随 Xcode 版本变化，这里从 simctl 里选第一台可用的 iPhone 模拟器，
# 避免在脚本里写死机型。可传入额外 -only-testing 过滤参数。
set -euo pipefail

UDID=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
data = json.load(sys.stdin)
for runtime, devices in sorted(data["devices"].items()):
    for device in devices:
        if device.get("isAvailable") and "iPhone" in device.get("name", ""):
            print(device["udid"])
            sys.exit(0)
sys.exit(1)
')

if [ -z "${UDID:-}" ]; then
  echo "没有可用的 iPhone 模拟器" >&2
  exit 1
fi

exec xcodebuild test \
  -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Debug \
  -destination "id=$UDID" \
  "$@"
