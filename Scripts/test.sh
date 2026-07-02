#!/bin/bash
# KanaSwipe 常规测试入口（本地与 CI 共用）。
# 按 R16 确定性审计结论，默认跑 3 次迭代以暴露 flake；
# 本地想快速跑一遍可 TEST_ITERATIONS=1 bash Scripts/test.sh
set -euo pipefail
cd "$(dirname "$0")/.."

SIMULATOR_NAME="${SIMULATOR_NAME:-iPhone 17}"
TEST_ITERATIONS="${TEST_ITERATIONS:-3}"

xcodebuild test \
  -project Remember-Japanese.xcodeproj \
  -scheme Remember-Japanese \
  -destination "platform=iOS Simulator,name=${SIMULATOR_NAME}" \
  -test-iterations "${TEST_ITERATIONS}"
