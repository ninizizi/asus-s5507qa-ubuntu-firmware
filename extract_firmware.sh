#!/usr/bin/env bash
set -uo pipefail

DOWNLOAD_DIR="${1:-$HOME/Downloads}"
WORK_DIR="/tmp/qcom_fw_extract/extracted"
TARGET_DIR="/lib/firmware/qcom/x1p42100/ASUSTeK/vivobook-s15"
UPDATES_DIR="/lib/firmware/updates/qcom/x1p42100/ASUSTeK/vivobook-s15"
QCOM_BASE_DIR="/lib/firmware/qcom"

echo "[1/4] Installing extraction tools..."
sudo apt-get update && sudo apt-get install -y p7zip-full cabextract

echo "[2/4] Extracting driver packages from $DOWNLOAD_DIR..."
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"
shopt -s nullglob
FILES=("$DOWNLOAD_DIR"/*.exe "$DOWNLOAD_DIR"/*.zip)

if [ ${#FILES[@]} -eq 0 ]; then
    echo "Error: No .exe or .zip files found in $DOWNLOAD_DIR" >&2
    exit 1
fi

for f in "${FILES[@]}"; do
    base=$(basename "$f")
    echo "Extracting: $base"
    7z x "$f" -o"$WORK_DIR/${base%.*}" -y >/dev/null 2>&1 || true
done

# Extract nested .cab or .exe archives
while IFS= read -r -d '' subfile; do
    7z x "$subfile" -o"${subfile%.*}_sub" -y >/dev/null 2>&1 || \
        cabextract -d "${subfile%.*}_sub" "$subfile" >/dev/null 2>&1 || true
done < <(find "$WORK_DIR" -type f \( -iname "*.cab" -o -iname "*.exe" \) -print0)

echo "[3/4] Copying firmware files (.mbn, .elf, .fw)..."
sudo mkdir -p "$TARGET_DIR" "$UPDATES_DIR" "$QCOM_BASE_DIR"

find "$WORK_DIR" -type f \( -iname "*.mbn" -o -iname "*.elf" \) -exec sudo cp -v {} "$TARGET_DIR/" \;
find "$WORK_DIR" -type f \( -iname "*.mbn" -o -iname "*.elf" \) -exec sudo cp -v {} "$UPDATES_DIR/" \;
find "$WORK_DIR" -type f -iname "*.fw" -exec sudo cp -v {} "$QCOM_BASE_DIR/" \;

rm -rf /tmp/qcom_fw_extract

echo "[4/4] Updating initramfs..."
sudo update-initramfs -u

echo "Done. Reboot with: sudo systemctl reboot -i"
