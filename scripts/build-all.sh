#!/usr/bin/env bash
# 一键全构建
set -euo pipefail
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT"

echo "========== [1/4] 内层 OVMF =========="
./scripts/build-inner.sh
echo "========== [2/4] 外层 OVMF =========="
./scripts/build-outer.sh
echo "========== [3/4] loader =========="
./scripts/build-loader.sh
echo "========== [4/4] ESP =========="
./scripts/make-esp.sh

echo
echo "✅ 全部完成。跑 ./scripts/run.sh [ISO路径] 启动"
