#!/usr/bin/env bash
# 启动 QEMU
# 用法: ./scripts/run.sh [ISO路径] [RAM_MB]
set -euo pipefail
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
if [ $# -lt 1 ]; then
    echo "用法: $0 <ISO路径> [RAM_MB]"
    echo ""
    echo "示例:"
    echo "  $0 ~/Downloads/alpine-standard-3.21.0-x86_64.iso"
    echo "  $0 ~/Downloads/Win10_22H2_English_x64.iso 4096"
    echo ""
    echo "注意: 你需要自己准备一个 64 位 UEFI 可启动的 ISO。"
    echo "     免费 ISO 推荐:"
    echo "       Alpine: https://alpinelinux.org/downloads/"
    echo "       Ubuntu: https://ubuntu.com/download/server"
    echo "       Debian: https://www.debian.org/CD/netinst/"
    exit 1
fi

ISO="$1"
RAM_MB="${2:-4096}"

if [ ! -f "$ISO" ]; then
    echo "❌ ISO 文件不存在: $ISO"
    exit 1
fi
QEMU="${QEMU:-qemu-system-x86_64}"
cd "$PROJECT"

if [ -f assets/outer/OVMF_CODE.fd ]; then
    OUTER_CODE="$PROJECT/assets/outer/OVMF_CODE.fd"
    OUTER_VARS="$PROJECT/assets/outer/OVMF_VARS.fd"
elif [ -f build/outer/OVMF_CODE.fd ]; then
    OUTER_CODE="$PROJECT/build/outer/OVMF_CODE.fd"
    OUTER_VARS="$PROJECT/build/outer/OVMF_VARS.fd"
else
    echo "❌ 没有外层 OVMF (assets/outer/ 或 build/outer/), 先跑 scripts/build-outer.sh"
    exit 1
fi
if [ ! -f build/esp.img ]; then
    echo "===== build/esp.img 不存在，自动构建 ====="
    "$PROJECT/scripts/make-esp.sh"
fi

cp "$OUTER_VARS" build/OVMF_VARS.fd
rm -f build/dbgcon.log
mdel -i build/esp.img@@1M "::/inner.txt" 2>/dev/null || true

echo "===== 启动 QEMU ====="
echo "  ISO     : $ISO"
echo "  RAM     : ${RAM_MB}MB"
echo "  Display : gtk (ramfb)"
echo

exec "$QEMU" -accel tcg -cpu qemu64 -M pc -m "$RAM_MB" -smp 2 \
  -vga none -device ramfb \
  -drive if=pflash,format=raw,readonly=on,file="$OUTER_CODE" \
  -drive if=pflash,format=raw,file=build/OVMF_VARS.fd \
  -drive file=build/esp.img,if=none,id=esp,format=raw \
  -device ide-hd,drive=esp,bootindex=1 \
  -drive file="$ISO",if=none,id=cd,media=cdrom,readonly=on \
  -device ide-cd,drive=cd,bootindex=2 \
  -serial stdio \
  -chardev file,id=dbg,path=build/dbgcon.log \
  -device isa-debugcon,iobase=0x402,chardev=dbg \
  -display gtk -no-reboot
