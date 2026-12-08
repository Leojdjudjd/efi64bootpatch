#!/usr/bin/env bash
# 编译外层 OVMF（X64，带 QemuVideoDxe，MEMFD=0x800000）
set -euo pipefail
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
EDK2="${EDK2:-$HOME/edk2}"
DSC="$EDK2/OvmfPkg/OvmfPkgX64.dsc"
FDF="$EDK2/OvmfPkg/OvmfPkgX64.fdf"
INC="$EDK2/OvmfPkg/Include/Fdf/OvmfPkgDefines.fdf.inc"

LOGO="$EDK2/MdeModulePkg/Logo/Logo.bmp"

for f in "$DSC" "$FDF" "$INC" "$LOGO"; do
    [ -f "$f.efi64bak" ] && mv "$f.efi64bak" "$f"
    cp "$f" "$f.efi64bak"
done
restore() { for f in "$DSC" "$FDF" "$INC" "$LOGO"; do [ -f "$f.efi64bak" ] && mv "$f.efi64bak" "$f"; done; }
trap restore EXIT
# 外层不替换 logo（默认蓝色）

sed -i 's|^\(\s*\)# OvmfPkg/QemuVideoDxe/QemuVideoDxe.inf|\1OvmfPkg/QemuVideoDxe/QemuVideoDxe.inf|' "$DSC"
sed -i 's|^\(\s*\)# INF\s\+OvmfPkg/QemuVideoDxe/QemuVideoDxe.inf|\1INF OvmfPkg/QemuVideoDxe/QemuVideoDxe.inf|' "$FDF"
sed -i 's/^DEFINE MEMFD_BASE_ADDRESS = .*/DEFINE MEMFD_BASE_ADDRESS = 0x800000/' "$INC"

echo "===== 外层 OVMF 配置 ====="
grep -E 'QemuVideoDxe|MEMFD_BASE_ADDRESS' "$DSC" "$FDF" "$INC" | head -5

cd "$EDK2"
export PYTHON_COMMAND=python3
set +u
source edksetup.sh >/dev/null
set -u
rm -rf Build/OvmfX64
build -a X64 -t GCC -p OvmfPkg/OvmfPkgX64.dsc -b DEBUG -j "$(nproc)"

mkdir -p "$PROJECT/build/outer" "$PROJECT/assets/outer"
cp Build/OvmfX64/DEBUG_GCC/FV/OVMF_CODE.fd "$PROJECT/build/outer/"
cp Build/OvmfX64/DEBUG_GCC/FV/OVMF_VARS.fd "$PROJECT/build/outer/"
cp Build/OvmfX64/DEBUG_GCC/FV/OVMF_CODE.fd "$PROJECT/assets/outer/"
cp Build/OvmfX64/DEBUG_GCC/FV/OVMF_VARS.fd "$PROJECT/assets/outer/"
echo "✅ 外层 OVMF: $PROJECT/build/outer/"
