#!/usr/bin/env bash
# boot.sh - 终极稳定版 (恢复安装时的总线拓扑)
set -euo pipefail

PROJECT="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT"

# 1. 清理 inner.txt，让外层必走 loader
mdel -i build/esp.img@@1M "::/inner.txt" 2>/dev/null || true

# 2. 重置 VARS
cp assets/outer/OVMF_VARS.fd build/OVMF_VARS.fd

ACCEL="tcg"; CPU="qemu64"
if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
    ACCEL="kvm"; CPU="host"
fi

echo "===== 启动 QEMU (完美拓扑版) ====="
echo "  Accel   : $ACCEL"

exec qemu-system-x86_64 \
  -accel "$ACCEL" -cpu "$CPU" \
  -M pc -m 4096 -smp 2 \
  -vga none -device ramfb \
  -drive if=pflash,format=raw,readonly=on,file=assets/outer/OVMF_CODE.fd \
  -drive if=pflash,format=raw,file=build/OVMF_VARS.fd \
  -drive file=build/esp.img,if=none,id=esp,format=raw \
  -device ide-hd,drive=esp,bootindex=1,bus=ide.0,unit=0 \
  -device ide-cd,bus=ide.1,unit=0 \
  -drive file=disks/win10-install.qcow2,if=none,id=data,format=qcow2,cache=writeback,aio=threads \
  -device ide-hd,drive=data,bootindex=2,bus=ide.1,unit=1 \
  -serial stdio \
  -chardev file,id=dbg,path=build/dbgcon.log \
  -device isa-debugcon,iobase=0x402,chardev=dbg \
  -display gtk
