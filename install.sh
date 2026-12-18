#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Please run with sudo: sudo ./install.sh"
    exit 1
fi

TARGET_USER="${SUDO_USER:-pi}"

apt-get update && apt-get install -y mpv alsa-utils

install -m 755 vitadock.sh /usr/local/bin/vitadock.sh
install -m 644 99-vitadock.rules /etc/udev/rules.d/99-vitadock.rules

sed "s/^User=.*/User=${TARGET_USER}/" vitadock.service > /etc/systemd/system/vitadock.service
chmod 644 /etc/systemd/system/vitadock.service

udevadm control --reload-rules
udevadm trigger
systemctl daemon-reload

echo "VitaDock installed for user '${TARGET_USER}'. Plug in your PS Vita to start!"
