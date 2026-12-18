#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Run as root: sudo ./setup1.sh"
    exit 1
fi

TARGET_USER="${SUDO_USER:-pi}"
TARGET_UID=$(id -u "$TARGET_USER")
CONF_FILE="/etc/vitadock.conf"
BACKTITLE="VitaDock Setup Wizard - CrashCortez"

# Locate active boot config (Bookworm/Trixie vs Bullseye)
BOOT_CFG="/boot/firmware/config.txt"
[[ ! -f "$BOOT_CFG" && -f "/boot/config.txt" ]] && BOOT_CFG="/boot/config.txt"

command -v whiptail >/dev/null 2>&1 || { apt-get update && apt-get install -y whiptail; }

# Detect board & RAM
PI_MODEL="Unknown"
[[ -r /proc/device-tree/model ]] && PI_MODEL=$(tr -d '\0' < /proc/device-tree/model)
TOTAL_RAM_MB=$(awk '/MemTotal/ {printf "%d", $2/1024}' /proc/meminfo)

if [[ "$PI_MODEL" == *"Pi 5"* || "$PI_MODEL" == *"Pi 500"* ]]; then
    TIER="high"; DEFAULT_PRESET="1"; DEFAULT_CSCALE="ewa_lanczossharp"; DRM_MODE="1920x1080@60"
    REC_GPU_MEM="dynamic"
elif [[ "$PI_MODEL" == *"Pi 4"* || "$PI_MODEL" == *"Pi 400"* || "$PI_MODEL" == *"Compute Module 4"* ]]; then
    TIER="medium-high"; DEFAULT_PRESET="1"; DEFAULT_CSCALE="bilinear"; DRM_MODE="1920x1080@60"
    REC_GPU_MEM="256"
elif [[ "$PI_MODEL" == *"Pi 3"* || "$PI_MODEL" == *"Zero 2"* ]]; then
    TIER="light"; DEFAULT_PRESET="3"; DEFAULT_CSCALE="bilinear"; DRM_MODE="1920x1080@60"
    REC_GPU_MEM="128"
else
    TIER="fallback"; DEFAULT_PRESET="3"; DEFAULT_CSCALE="bilinear"; DRM_MODE="1280x720@60"
    REC_GPU_MEM="128"
fi

DETECTED_RES="None"
for st in /sys/class/drm/card*-*/status; do
    if [[ -r "$st" ]] && grep -q "^connected$" "$st"; then
        mf="${st%/status}/modes"
        [[ -r "$mf" ]] && { DETECTED_RES=$(head -n 1 "$mf"); break; }
    fi
done

if [[ -S "/run/user/${TARGET_UID}/wayland-0" || ( -d "/tmp/.X11-unix" && -n "$(ls -A /tmp/.X11-unix 2>/dev/null)" ) ]]; then
    SESSION_MODE="desktop"
else
    SESSION_MODE="drm"
fi

SCALE_FILTER="ewa_lanczossharp"; CSCALE_FILTER="$DEFAULT_CSCALE"; AUDIO_BUFFER="0.02"; PRESET_NAME="Sharp"
if [[ "$DEFAULT_PRESET" == "3" ]]; then
    SCALE_FILTER="bilinear"; CSCALE_FILTER="bilinear"; PRESET_NAME="Fast"
fi
[[ -r "$CONF_FILE" ]] && source "$CONF_FILE"

set_boot_opt() {
    local key="$1" val="$2"
    [[ ! -f "$BOOT_CFG" ]] && return 1
    cp -n "$BOOT_CFG" "${BOOT_CFG}.vitadock.bak"
    sed -i "/^[[:space:]]*${key}=/d" "$BOOT_CFG"
    [[ -n "$val" ]] && echo "${key}=${val}" >> "$BOOT_CFG"
}

get_boot_opt() {
    local key="$1"
    [[ -f "$BOOT_CFG" ]] && grep -E "^[[:space:]]*${key}=" "$BOOT_CFG" | tail -n 1 | cut -d'=' -f2 || echo "default"
}

apply_preset() {
    case "$1" in
        1) PRESET_NAME="Sharp"; SCALE_FILTER="ewa_lanczossharp"; CSCALE_FILTER="$DEFAULT_CSCALE" ;;
        2) PRESET_NAME="Pixel"; SCALE_FILTER="nearest"; CSCALE_FILTER="nearest" ;;
        3) PRESET_NAME="Fast"; SCALE_FILTER="bilinear"; CSCALE_FILTER="bilinear" ;;
    esac
}

write_config() {
    cat > "$CONF_FILE" <<EOF
PI_TIER="${TIER}"
SESSION_MODE="${SESSION_MODE}"
TARGET_UID="${TARGET_UID}"
SCALE_FILTER="${SCALE_FILTER}"
CSCALE_FILTER="${CSCALE_FILTER}"
DRM_MODE="${DRM_MODE}"
AUDIO_BUFFER="${AUDIO_BUFFER}"
EOF
}

install_vitadock() {
    clear
    apt-get update
    apt-get install -y mpv alsa-utils v4l-utils
    apt-get install -y --only-upgrade mpv alsa-utils v4l-utils

    if ! command -v mpv >/dev/null 2>&1; then
        whiptail --backtitle "$BACKTITLE" --title "Error" --msgbox "mpv install failed." 8 50
        exit 1
    fi

    write_config
    install -m 755 vitadock.sh /usr/local/bin/vitadock.sh
    install -m 644 99-vitadock.rules /etc/udev/rules.d/99-vitadock.rules
    sed -e "s/^User=.*/User=${TARGET_USER}/" -e "s|__UID__|${TARGET_UID}|g" \
        vitadock.service > /etc/systemd/system/vitadock.service
    chmod 644 /etc/systemd/system/vitadock.service

    udevadm control --reload-rules && udevadm trigger && systemctl daemon-reload
    whiptail --backtitle "$BACKTITLE" --title "Done" \
        --msgbox "VitaDock installed!\nPreset: ${PRESET_NAME} | Mode: ${SESSION_MODE}\nPlug in your PS Vita to start." 11 60
}

tune_hardware() {
    local cur_usb cur_gpu
    cur_usb=$(get_boot_opt "usb_max_current_enable")
    cur_gpu=$(get_boot_opt "gpu_mem")

    HW_CHOICE=$(whiptail --backtitle "$BACKTITLE" --title "Power & Memory Tuning (${BOOT_CFG})" \
        --menu "Current -> usb_max_current_enable: ${cur_usb} | gpu_mem: ${cur_gpu}\nRecommended gpu_mem for this board: ${REC_GPU_MEM}" \
        17 76 5 \
        "1" "Apply Recommended Hardware Tuning for this Pi" \
        "2" "Toggle Pi 5 High-Current USB (1.6A Charging - requires 27W PSU)" \
        "3" "Balanced RAM Split (gpu_mem=128 - best for 512MB/1GB Pi 3/Zero 2)" \
        "4" "GPU-Heavy Split (gpu_mem=256 - best for 2GB+ Pi 4 shaders)" \
        "5" "Reset Boot Options to OS Defaults" \
        3>&1 1>&2 2>&3) || return 0

    case "$HW_CHOICE" in
        1)
            if [[ "$PI_MODEL" == *"Pi 5"* || "$PI_MODEL" == *"Pi 500"* ]]; then
                set_boot_opt "usb_max_current_enable" "1"
                set_boot_opt "gpu_mem" ""
            else
                set_boot_opt "gpu_mem" "$REC_GPU_MEM"
            fi
            ;;
        2)
            if [[ "$cur_usb" == "1" ]]; then
                set_boot_opt "usb_max_current_enable" ""
            else
                set_boot_opt "usb_max_current_enable" "1"
            fi
            ;;
        3) set_boot_opt "gpu_mem" "128" ;;
        4) set_boot_opt "gpu_mem" "256" ;;
        5)
            set_boot_opt "usb_max_current_enable" ""
            set_boot_opt "gpu_mem" ""
            ;;
    esac

    if whiptail --backtitle "$BACKTITLE" --title "Reboot Required" \
        --yesno "Boot settings updated in ${BOOT_CFG}.\nA reboot is required for changes to take effect. Reboot now?" 10 64; then
        reboot
    fi
}

uninstall_vitadock() {
    if whiptail --backtitle "$BACKTITLE" --title "Uninstall" \
        --yesno "Remove VitaDock services, rules, scripts, and config?" 9 58; then
        systemctl stop vitadock.service 2>/dev/null || true
        rm -f /etc/systemd/system/vitadock.service /etc/udev/rules.d/99-vitadock.rules /usr/local/bin/vitadock.sh "$CONF_FILE"
        udevadm control --reload-rules && udevadm trigger && systemctl daemon-reload
        whiptail --backtitle "$BACKTITLE" --title "Removed" --msgbox "VitaDock uninstalled." 8 45
    fi
}

if [[ ! -t 0 ]]; then
    apply_preset "$DEFAULT_PRESET"; install_vitadock; exit 0
fi

while true; do
    CHOICE=$(whiptail --backtitle "$BACKTITLE" --title "VitaDock Setup Menu" \
        --menu "Board: ${PI_MODEL} (${TOTAL_RAM_MB}MB) | Display: ${DETECTED_RES} (${SESSION_MODE})" \
        19 76 7 \
        "1" "Quick Install / Update" \
        "2" "Video Upscaling Preset (${PRESET_NAME})" \
        "3" "Audio Buffer & Display Mode (${AUDIO_BUFFER}s / ${SESSION_MODE})" \
        "4" "Power & CPU/GPU Memory Tuning (USB 1.6A / gpu_mem)" \
        "5" "View Live Diagnostics" \
        "6" "Uninstall VitaDock" \
        "7" "Exit" \
        3>&1 1>&2 2>&3) || exit 0

    case "$CHOICE" in
        1) install_vitadock ;;
        2)
            P=$(whiptail --backtitle "$BACKTITLE" --title "Upscaling" --default-item "$DEFAULT_PRESET" \
                --menu "Choose scaling filter:" 14 68 3 \
                "1" "Sharp (ewa_lanczossharp - Pi 4/5)" \
                "2" "Pixel (nearest - 2D/PSP/PS1)" \
                "3" "Fast (bilinear - Pi 3/Zero 2 W)" 3>&1 1>&2 2>&3) || continue
            apply_preset "$P"
            [[ -f /usr/local/bin/vitadock.sh ]] && write_config
            ;;
        3)
            B=$(whiptail --backtitle "$BACKTITLE" --title "Audio Buffer" \
                --menu "ALSA latency buffer:" 14 64 3 \
                "0.02" "20 ms (Lowest lag)" "0.04" "40 ms (Balanced)" "0.06" "60 ms (Safe)" 3>&1 1>&2 2>&3) || continue
            AUDIO_BUFFER="$B"
            M=$(whiptail --backtitle "$BACKTITLE" --title "Display Mode" \
                --menu "Output mode:" 12 64 2 \
                "drm" "Console / Lite (DRM)" "desktop" "Desktop (Wayland/X11)" 3>&1 1>&2 2>&3) || continue
            SESSION_MODE="$M"
            [[ -f /usr/local/bin/vitadock.sh ]] && write_config
            ;;
        4) tune_hardware ;;
        5)
            V_STAT="Disconnected"; [[ -e /dev/vitavideo ]] && V_STAT="Connected ($(readlink -f /dev/vitavideo))"
            A_STAT=$(grep -iE "vitastream|PSVita" /proc/asound/cards 2>/dev/null | head -n 1 | xargs || true)
            [[ -z "$A_STAT" ]] && A_STAT="Not detected"
            whiptail --backtitle "$BACKTITLE" --title "Live Diagnostics" \
                --msgbox "Board   : ${PI_MODEL}\nPlayer  : $(mpv --version 2>/dev/null | head -n 1 || echo missing)\nService : $(systemctl is-active vitadock.service 2>/dev/null || echo inactive)\nVideo   : ${V_STAT}\nAudio   : ${A_STAT}\nUSB Max : $(get_boot_opt usb_max_current_enable) | GPU Mem: $(get_boot_opt gpu_mem)" 15 74
            ;;
        6) uninstall_vitadock ;;
        7) exit 0 ;;
    esac
done
