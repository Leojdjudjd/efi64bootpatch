#!/usr/bin/env bash
# 启动 QEMU
# 用法: ./scripts/run.sh [ISO路径] [RAM_MB]
set -euo pipefail
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
ISO="${1:-/home/leo/10.iso}"
RAM_MB="${2:-4096}"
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
[ -f build/esp.img ] || { echo "❌ 先跑 scripts/make-esp.sh"; exit 1; }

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
