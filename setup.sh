BOOT_CFG="/boot/firmware/config.txt"
[[ ! -f "$BOOT_CFG" && -f "/boot/config.txt" ]] && BOOT_CFG="/boot/config.txt"

if [[ -t 0 && -f "$BOOT_CFG" ]]; then
    echo ""
    echo "=== Optional Hardware Tuning (${BOOT_CFG}) ==="
    if [[ "$PI_MODEL" == *"Pi 5"* || "$PI_MODEL" == *"Pi 500"* ]]; then
        read -r -p "Enable Pi 5 1.6A USB charging (usb_max_current_enable=1)? Requires 27W PSU [y/N]: " OPT_USB
        if [[ "$OPT_USB" =~ ^[Yy]$ ]]; then
            cp -n "$BOOT_CFG" "${BOOT_CFG}.vitadock.bak"
            sed -i '/^[[:space:]]*usb_max_current_enable=/d' "$BOOT_CFG"
            echo "usb_max_current_enable=1" >> "$BOOT_CFG"
            echo "Enabled usb_max_current_enable=1 (reboot required)."
        fi
    else
        read -r -p "Adjust GPU/CPU RAM split (1=128MB, 2=256MB, Enter=skip)? [1/2/N]: " OPT_GPU
        if [[ "$OPT_GPU" == "1" || "$OPT_GPU" == "2" ]]; then
            GPU_VAL=$([[ "$OPT_GPU" == "1" ]] && echo "128" || echo "256")
            cp -n "$BOOT_CFG" "${BOOT_CFG}.vitadock.bak"
            sed -i '/^[[:space:]]*gpu_mem=/d' "$BOOT_CFG"
            echo "gpu_mem=${GPU_VAL}" >> "$BOOT_CFG"
            echo "Set gpu_mem=${GPU_VAL} (reboot required)."
        fi
    fi
fi
