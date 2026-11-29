# ASUS Vivobook S 15 (S5507QA) — Ubuntu 26.04 Firmware Fix

Fix for missing battery status and Adreno GPU firmware on the **ASUS Vivobook S 15 (`S5507QA`, Snapdragon X Plus `x1p42100`)** running Ubuntu 26.04.1 LTS (ARM64) after a full disk wipe (no Windows partition left).

## Why this is needed

Without an existing Windows partition, `qcom-firmware-extract` currently fails on this model:

```text
Error: Device is currently not supported
```

This leaves required Qualcomm blobs missing (`qcdxkmsucpurwa.mbn`, `adsp_dtbs.elf`, `cdsp_dtbs.elf`, `gen71500_sqe.fw`), resulting in:
- No battery indicator or charge reporting (`qcom-battmgr-bat` fails to initialize without `adsp_dtbs.elf`).
- Repeated GPU ZAP shader load failures in `dmesg`.

## Tested Setup

- **Hardware**: ASUS Vivobook S 15 `S5507QA` (Snapdragon X Plus / `x1p42100`)
- **OS**: Ubuntu 26.04.1 LTS ARM64 (`7.0.0-44-generic`)

## Steps

### 1. Download official drivers from ASUS
Go to the ASUS Support page for **`S5507QA`** (`Driver & Tools` -> `Windows 11 64-bit`) and download these packages into `~/Downloads`:
- **Chipset** (Qualcomm Platform / System Control Interface — contains `adsp_dtbs.elf`, `cdsp_dtbs.elf`, etc.)
- **Graphics** (Qualcomm Adreno Graphics — contains `qcdxkmsucpurwa.mbn`, `gen71500_sqe.fw`)
- **Audio** *(optional)*

### 2. Extract and install firmware
Run the following commands in your terminal to extract `.mbn`, `.elf`, and `.fw` files from the downloaded packages and update `initramfs`:

```bash
sudo apt-get update && sudo apt-get install -y p7zip-full cabextract

WORK_DIR="/tmp/qcom_fw_extract/extracted"
TARGET_DIR="/lib/firmware/qcom/x1p42100/ASUSTeK/vivobook-s15"
UPDATES_DIR="/lib/firmware/updates/qcom/x1p42100/ASUSTeK/vivobook-s15"

rm -rf "$WORK_DIR" && mkdir -p "$WORK_DIR"
shopt -s nullglob
for f in ~/Downloads/*.exe ~/Downloads/*.zip; do
    base=$(basename "$f")
    7z x "$f" -o"$WORK_DIR/${base%.*}" -y >/dev/null 2>&1 || true
done

while IFS= read -r -d '' subfile; do
    7z x "$subfile" -o"${subfile%.*}_sub" -y >/dev/null 2>&1 || \
        cabextract -d "${subfile%.*}_sub" "$subfile" >/dev/null 2>&1 || true
done < <(find "$WORK_DIR" -type f \( -iname "*.cab" -o -iname "*.exe" \) -print0)

sudo mkdir -p "$TARGET_DIR" "$UPDATES_DIR" /lib/firmware/qcom
find "$WORK_DIR" -type f \( -iname "*.mbn" -o -iname "*.elf" \) -exec sudo cp -v {} "$TARGET_DIR/" \;
find "$WORK_DIR" -type f \( -iname "*.mbn" -o -iname "*.elf" \) -exec sudo cp -v {} "$UPDATES_DIR/" \;
find "$WORK_DIR" -type f -iname "*.fw" -exec sudo cp -v {} /lib/firmware/qcom/ \;

rm -rf /tmp/qcom_fw_extract
sudo update-initramfs -u
```

### 3. Reboot
GNOME session inhibitors may block a standard `reboot`, so force it with:

```bash
sudo systemctl reboot -i
```

## Verify

```bash
sudo dmesg | grep -i -E "firmware|adsp|battmgr|purwa"
```

Battery percentage in the top bar and GPU acceleration should work right after boot.

## Note

Do not commit extracted `.mbn`, `.elf`, or `.fw` binaries to GitHub. Extract them locally from ASUS's official driver packages.
