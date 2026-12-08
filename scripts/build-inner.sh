#!/usr/bin/env bash
# Build inner OVMF (X64, no QemuVideoDxe, MEMFD=0x40000000, red INNER logo)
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

sed -i 's|^\(\s*\)OvmfPkg/QemuVideoDxe/QemuVideoDxe.inf|\1# OvmfPkg/QemuVideoDxe/QemuVideoDxe.inf|' "$DSC"
sed -i 's|^\(\s*\)INF\s\+OvmfPkg/QemuVideoDxe/QemuVideoDxe.inf|\1# INF OvmfPkg/QemuVideoDxe/QemuVideoDxe.inf|' "$FDF"
sed -i 's/^DEFINE MEMFD_BASE_ADDRESS = .*/DEFINE MEMFD_BASE_ADDRESS = 0x40000000/' "$INC"

INNER_LOGO="$PROJECT/assets/inner_logo.bmp"
if [ -f "$INNER_LOGO" ]; then
    echo "===== Applying inner red logo: $INNER_LOGO ====="
    cp "$INNER_LOGO" "$LOGO"
    ls -l "$LOGO"
else
    echo "===== $INNER_LOGO not found, using default logo ====="
fi

echo "===== Inner OVMF config ====="
grep -E 'QemuVideoDxe|MEMFD_BASE_ADDRESS' "$DSC" "$FDF" "$INC" | head -5

cd "$EDK2"
export PYTHON_COMMAND=python3
set +u
source edksetup.sh >/dev/null
set -u
rm -rf Build/OvmfX64
build -a X64 -t GCC -p OvmfPkg/OvmfPkgX64.dsc -b DEBUG -j "$(nproc)"

cp Build/OvmfX64/DEBUG_GCC/FV/OVMF.fd "$PROJECT/OVMF32.fd"
echo "OK: $PROJECT/OVMF32.fd"
