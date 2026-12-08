#!/usr/bin/env bash
# 组装 ESP：Shell.efi 作为 BOOTX64.EFI，loader.efi + startup.nsh
set -euo pipefail
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
EDK2="${EDK2:-$HOME/edk2}"
cd "$PROJECT"

ESP_SIZE_MB="${ESP_SIZE_MB:-1024}" ./make_esp.sh
IMG="build/esp.img@@1M"

SHELL_EFI=""
for p in \
    "$PROJECT/assets/Shell.efi" \
    "$EDK2/Build/OvmfX64/DEBUG_GCC/X64/ShellPkg/Application/Shell/Shell/OUTPUT/Shell.efi" \
    "$EDK2/Build/Shell/DEBUG_GCC/X64/ShellPkg/Application/Shell/Shell/OUTPUT/Shell.efi"; do
    [ -f "$p" ] && SHELL_EFI="$p" && break
done
[ -n "$SHELL_EFI" ] || { echo "❌ 找不到 Shell.efi (assets/Shell.efi 也不在)"; exit 1; }

echo "===== Shell.efi: $SHELL_EFI ====="
mcopy -o -i "$IMG" "$SHELL_EFI" "::/EFI/BOOT/BOOTX64.EFI"

if [ -f "$PROJECT/BOOTX64.EFI" ]; then
    LOADER="$PROJECT/BOOTX64.EFI"
elif [ -f "$PROJECT/assets/BOOTX64.EFI" ]; then
    LOADER="$PROJECT/assets/BOOTX64.EFI"
else
    echo "❌ 没有 BOOTX64.EFI (assets/ 或项目根)"
    exit 1
fi
mcopy -o -i "$IMG" "$LOADER" "::/loader.efi"

cat > /tmp/startup.nsh <<'NSH'
@echo -off

if not exist fs0:\inner.txt then
  echo [Outer] Creating marker and launching loader...
  cp fs0:\startup.nsh fs0:\inner.txt
  fs0:\loader.efi
  exit
endif

echo ==============================================
echo Inner OVMF reached.
echo Deleting marker to prevent next boot skip...
del fs0:\inner.txt
echo ==============================================
map -r
for %f in fs1 fs2 fs3 fs4 fs5
  if exist %f:\EFI\BOOT\BOOTX64.EFI then
    echo [Inner] Booting OS from %f:
    %f:\EFI\BOOT\BOOTX64.EFI
  endif
endfor
echo [Inner] No OS found, staying in Shell.
NSH

mcopy -o -i "$IMG" /tmp/startup.nsh "::/startup.nsh"

echo "===== ESP 内容 ====="
mdir -i "$IMG" ::
