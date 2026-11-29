# ASUS Vivobook S 15 (S5507QA) — Ubuntu 26.04 Firmware Fix

Fix for missing battery status and Adreno GPU firmware on the **ASUS Vivobook S 15 (`S5507QA`, Snapdragon X Plus `x1p42100`)** running Ubuntu 26.04.1 LTS (ARM64) after a full disk wipe (no Windows partition left).

## Why this is needed

Without an existing Windows partition, `qcom-firmware-extract` currently fails on this model:

```text
Error: Device is currently not supported
