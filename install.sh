#!/usr/bin/env bash
set -euo pipefail

# FedoraPulse Universal Installer (kernel-cleaner + disk-pulse)
# Usage:
#   sudo ./install.sh              # Interactive (asks which tools to install)
#   sudo ./install.sh --all        # Install both without prompts
#   sudo ./install.sh --kernel     # Install only kernel-cleaner
#   sudo ./install.sh --disk       # Install only disk-pulse
#   sudo ./install.sh --uninstall  # Remove installed files, sudoers, and timers

if [[ "$EUID" -ne 0 ]]; then
    echo "[-] Please run with sudo: sudo $0 $*" >&2
    exit 1
fi

TARGET_USER="${SUDO_USER:-}"
if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
    echo "[-] Run via sudo from your normal user account (SUDO_USER is empty)." >&2
    exit 1
fi

TARGET_UID="$(id -u "$TARGET_USER")"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

DO_KERNEL=0
DO_DISK=0
DO_UNINSTALL=0

if (( $# == 0 )); then
    read -r -p "Install kernel-cleaner (auto-clean old Fedora kernels)? [Y/n]: " a1
    [[ "${a1,,}" != "n" && "${a1,,}" != "no" ]] && DO_KERNEL=1
    read -r -p "Install disk-pulse (low-power cache & disk guard)? [Y/n]: " a2
    [[ "${a2,,}" != "n" && "${a2,,}" != "no" ]] && DO_DISK=1
else
    for arg in "$@"; do
        case "$arg" in
            --all) DO_KERNEL=1; DO_DISK=1 ;;
            --kernel|--kernel-cleaner) DO_KERNEL=1 ;;
            --disk|--disk-pulse) DO_DISK=1 ;;
            --uninstall) DO_UNINSTALL=1 ;;
            -h|--help)
                grep '^# ' "$0" | sed 's/^# //'
                exit 0
                ;;
            *)
                echo "Unknown option: $arg" >&2
                exit 1
                ;;
        esac
    done
fi

run_user_systemctl() {
    if [[ -d "/run/user/${TARGET_UID}" ]]; then
        runuser -u "$TARGET_USER" -- env \
            XDG_RUNTIME_DIR="/run/user/${TARGET_UID}" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${TARGET_UID}/bus" \
            systemctl --user "$@" 2>/dev/null || true
    fi
}

if (( DO_UNINSTALL == 1 )); then
    echo "[*] Uninstalling FedoraPulse..."
    run_user_systemctl disable --now kernel-cleaner-watch.path kernel-cleaner-watch.service disk-pulse.timer
    rm -f /usr/local/bin/kernel-cleaner /usr/local/bin/disk-pulse /usr/local/bin/disk-pulse-root
    rm -rf /usr/local/share/kernel-cleaner /usr/local/share/disk-pulse /var/lib/kernel-cleaner
    rm -f /etc/profile.d/kernel-cleaner.sh
    rm -f /etc/sudoers.d/kernel-cleaner /etc/sudoers.d/disk-pulse
    rm -f /etc/systemd/user/kernel-cleaner-watch.path /etc/systemd/user/kernel-cleaner-watch.service
    rm -f /etc/systemd/user/disk-pulse.service /etc/systemd/user/disk-pulse.timer
    run_user_systemctl daemon-reload
    echo "[+] Uninstalled cleanly."
    exit 0
fi

# Dependency check
for cmd in dnf rpm grubby visudo systemctl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "[-] Missing required command: $cmd (this suite targets Fedora/DNF systems)." >&2
        exit 1
    fi
done

if ! command -v quickshell >/dev/null 2>&1; then
    echo "[!] Note: 'quickshell' not found. Popups will fall back to terminal mode."
fi

if (( DO_KERNEL == 1 )); then
    echo "[*] Installing kernel-cleaner..."
    SUDO_USER="$TARGET_USER" bash "${SCRIPT_DIR}/kernel-cleaner/install.sh" >/dev/null
    run_user_systemctl daemon-reload
    run_user_systemctl enable --now kernel-cleaner-watch.path kernel-cleaner-watch.service
    echo "[+] kernel-cleaner installed and enabled for $TARGET_USER."
fi

if (( DO_DISK == 1 )); then
    echo "[*] Installing disk-pulse..."
    SUDO_USER="$TARGET_USER" bash "${SCRIPT_DIR}/disk-pulse/install.sh" >/dev/null
    run_user_systemctl daemon-reload
    run_user_systemctl enable --now disk-pulse.timer
    echo "[+] disk-pulse installed and enabled for $TARGET_USER."
fi

echo ""
echo "Done! Commands available:"
(( DO_KERNEL == 1 )) && echo "  kernel-cleaner status | update | ui"
(( DO_DISK == 1 )) && echo "  disk-pulse status | ui --force | clean"
