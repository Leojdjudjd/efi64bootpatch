#!/usr/bin/env bash
# 生成常量 + 编译 BOOTX64.EFI
set -euo pipefail
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT"

[ -f OVMF32.fd ] || { echo "❌ 没有 OVMF32.fd，先跑 scripts/build-inner.sh"; exit 1; }

mkdir -p build
echo "===== 编译 BOOTX64.EFI ====="
# Makefile 依赖规则会自动跑 gen_ovmf32.py；payload 是 efi32boot 遗留的 32 位目标，64→64 不需要
make TOOLCHAIN_PREFIX="/usr/bin/" all

echo "✅ BOOTX64.EFI 已生成"
file BOOTX64.EFI
