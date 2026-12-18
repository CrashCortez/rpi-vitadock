BOOT_CFG="/boot/firmware/config.txt"
[[ ! -f "$BOOT_CFG" && -f "/boot/config.txt" ]] && BOOT_CFG="/boot/config.txt"

if [[ -f "$BOOT_CFG" ]]; then
    cp -n "$BOOT_CFG" "${BOOT_CFG}.vitadock.bak"
    if [[ "$PI_MODEL" == *"Pi 5"* || "$PI_MODEL" == *"Pi 500"* ]]; then
        sed -i '/^[[:space:]]*usb_max_current_enable=/d' "$BOOT_CFG"
        echo "usb_max_current_enable=1" >> "$BOOT_CFG"
        echo "Boot Config      : Enabled 1.6A USB charging (usb_max_current_enable=1)"
    elif [[ "$PI_MODEL" == *"Pi 4"* || "$PI_MODEL" == *"Pi 400"* ]]; then
        sed -i '/^[[:space:]]*gpu_mem=/d' "$BOOT_CFG"
        echo "gpu_mem=256" >> "$BOOT_CFG"
        echo "Boot Config      : Set gpu_mem=256 for GPU upscaling"
    elif [[ "$PI_MODEL" == *"Pi 3"* || "$PI_MODEL" == *"Zero 2"* ]]; then
        sed -i '/^[[:space:]]*gpu_mem=/d' "$BOOT_CFG"
        echo "gpu_mem=128" >> "$BOOT_CFG"
        echo "Boot Config      : Set gpu_mem=128 (balanced CPU/GPU split)"
    fi
fi
