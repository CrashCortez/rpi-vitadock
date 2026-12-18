#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Please run with sudo: sudo ./uninstall.sh"
    exit 1
fi

echo "Stopping VitaDock service..."
systemctl stop vitadock.service 2>/dev/null || true

echo "Removing system files..."
rm -f /etc/systemd/system/vitadock.service
rm -f /etc/udev/rules.d/99-vitadock.rules
rm -f /usr/local/bin/vitadock.sh
rm -f /etc/vitadock.conf

udevadm control --reload-rules
udevadm trigger
systemctl daemon-reload

echo "VitaDock has been uninstalled."
