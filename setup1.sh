tune_hardware() {
    local cur_usb cur_gpu
    cur_usb=$(get_boot_opt "usb_max_current_enable")
    cur_gpu=$(get_boot_opt "gpu_mem")

    HW_CHOICE=$(whiptail --backtitle "$BACKTITLE" --title "Optional Power & Memory Tuning (${BOOT_CFG})" \
        --menu "Current -> usb_max_current_enable: ${cur_usb} | gpu_mem: ${cur_gpu}\nNothing is changed unless you select an option below:" \
        16 76 4 \
        "1" "Toggle Pi 5 High-Current USB (1.6A Charging - requires 27W PSU)" \
        "2" "Set gpu_mem=128 (Balanced RAM split for 512MB/1GB Pi 3 / Zero 2)" \
        "3" "Set gpu_mem=256 (Extra GPU RAM for 2GB+ Pi 4 shaders)" \
        "4" "Reset Both to OS Defaults" \
        3>&1 1>&2 2>&3) || return 0

    case "$HW_CHOICE" in
        1)
            if [[ "$cur_usb" == "1" ]]; then
                set_boot_opt "usb_max_current_enable" ""
            else
                set_boot_opt "usb_max_current_enable" "1"
            fi
            ;;
        2) set_boot_opt "gpu_mem" "128" ;;
        3) set_boot_opt "gpu_mem" "256" ;;
        4)
            set_boot_opt "usb_max_current_enable" ""
            set_boot_opt "gpu_mem" ""
            ;;
    esac

    if whiptail --backtitle "$BACKTITLE" --title "Reboot Required" \
        --yesno "Boot settings updated in ${BOOT_CFG}.\nA reboot is required for changes to take effect. Reboot now?" 10 64; then
        reboot
    fi
}
