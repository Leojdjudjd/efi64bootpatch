#!/usr/bin/env bash
# 生成常量 + 编译 BOOTX64.EFI
set -euo pipefail
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT"

[ -f OVMF32.fd ] || { echo "❌ 没有 OVMF32.fd，先跑 scripts/build-inner.sh"; exit 1; }

echo "===== 生成 ovmf32_constants.h ====="
rm -f build/ovmf32_constants.h
python3 tools/gen_ovmf32.py OVMF32.fd build/ovmf32_constants.h

echo "===== 编译 BOOTX64.EFI ====="
make TOOLCHAIN_PREFIX="/usr/bin/" all payload

echo "✅ BOOTX64.EFI 已生成"
file BOOTX64.EFI
