#!/bin/bash
# KanaSwipe 常规测试入口（本地与 CI 共用）。
# 按 R16 确定性审计结论，默认跑 3 次迭代以暴露 flake；
# 本地想快速跑一遍可 TEST_ITERATIONS=1 bash Scripts/test.sh
#
# 折叠屏适配（R21）：需用 iOS 27.1+ SDK（Xcode 27.1+）构建，应用才能铺满 iPhone Duo 内屏。
# - SIMULATOR_NAME 未指定时：优先用已安装的 iPhone 17，否则取第一个可用 iPhone 模拟器。
# - 若已安装名称含 "Duo" 的模拟器，会额外在其上再跑一遍（ALSO_TEST_DUO=0 可关闭）。
set -euo pipefail
cd "$(dirname "$0")/.."

TEST_ITERATIONS="${TEST_ITERATIONS:-3}"
ALSO_TEST_DUO="${ALSO_TEST_DUO:-1}"

available_iphones() {
  xcrun simctl list devices available 2>/dev/null \
    | sed -nE 's/^[[:space:]]+(iPhone[^(]*[^( ])[[:space:]]*\(.*/\1/p' \
    | awk '!seen[$0]++'
}

if [ -z "${SIMULATOR_NAME:-}" ]; then
  if available_iphones | grep -qx "iPhone 17"; then
    SIMULATOR_NAME="iPhone 17"
  else
    SIMULATOR_NAME="$(available_iphones | grep -vi duo | head -n 1 || true)"
  fi
fi

if [ -z "${SIMULATOR_NAME}" ]; then
  echo "error: 没有可用的 iPhone 模拟器。请在 Xcode > Settings > Components 安装 iOS 模拟器运行时。" >&2
  exit 1
fi

run_tests() {
  echo "==> Testing on ${1} (iterations: ${TEST_ITERATIONS})"
  # xcodebuild 不接受 -test-iterations 1，单次运行时不传该参数。
  local iteration_args=()
  if [ "${TEST_ITERATIONS}" -gt 1 ]; then
    iteration_args=(-test-iterations "${TEST_ITERATIONS}")
  fi
  xcodebuild test \
    -project Remember-Japanese.xcodeproj \
    -scheme Remember-Japanese \
    -destination "platform=iOS Simulator,name=${1}" \
    ${iteration_args[@]+"${iteration_args[@]}"}
}

run_tests "${SIMULATOR_NAME}"

if [ "${ALSO_TEST_DUO}" = "1" ]; then
  DUO_NAME="$(available_iphones | grep -i duo | head -n 1 || true)"
  if [ -n "${DUO_NAME}" ] && [ "${DUO_NAME}" != "${SIMULATOR_NAME}" ]; then
    run_tests "${DUO_NAME}"
  else
    echo "==> 未找到 iPhone Duo 模拟器，跳过折叠屏测试。"
  fi
fi
