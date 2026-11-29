#!/usr/bin/env bash
set -euo pipefail

if [[ "$EUID" -ne 0 ]]; then
    echo "Please run with sudo: sudo $0" >&2
    exit 1
fi

TARGET_USER="${SUDO_USER:-}"
if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
    echo "Could not determine non-root target user (SUDO_USER is empty)." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_MAIN="/usr/local/bin/disk-pulse"
BIN_ROOT="/usr/local/bin/disk-pulse-root"
SHARE_DIR="/usr/local/share/disk-pulse"
SYSTEMD_USER_DIR="/etc/systemd/user"
SUDOERS_DEST="/etc/sudoers.d/disk-pulse"

install -o root -g root -m 0755 "${SCRIPT_DIR}/disk-pulse" "$BIN_MAIN"
install -o root -g root -m 0755 "${SCRIPT_DIR}/disk-pulse-root" "$BIN_ROOT"
echo "[+] Installed $BIN_MAIN and $BIN_ROOT (root:root 0755)"

install -d -o root -g root -m 0755 "$SHARE_DIR"
install -o root -g root -m 0644 "${SCRIPT_DIR}/popup.qml" "${SHARE_DIR}/popup.qml"
echo "[+] Installed ${SHARE_DIR}/popup.qml"

install -d -o root -g root -m 0755 "$SYSTEMD_USER_DIR"
install -o root -g root -m 0644 "${SCRIPT_DIR}/disk-pulse.service" "${SYSTEMD_USER_DIR}/disk-pulse.service"
install -o root -g root -m 0644 "${SCRIPT_DIR}/disk-pulse.timer" "${SYSTEMD_USER_DIR}/disk-pulse.timer"
echo "[+] Installed systemd user timer & service"

TMP_SUDOERS="$(mktemp)"
trap 'rm -f "$TMP_SUDOERS"' EXIT

cat <<EOF > "$TMP_SUDOERS"
# Allow ${TARGET_USER} to run only the hardcoded root cache cleaner
${TARGET_USER} ALL=(root) NOPASSWD: ${BIN_ROOT}
EOF

chmod 0440 "$TMP_SUDOERS"
visudo -cf "$TMP_SUDOERS"
install -o root -g root -m 0440 "$TMP_SUDOERS" "$SUDOERS_DEST"
echo "[+] Validated and installed $SUDOERS_DEST"

echo ""
echo "Installation complete!"
echo "Enable the battery-friendly daily timer (run as your normal user, NOT sudo):"
echo "  systemctl --user daemon-reload && systemctl --user enable --now disk-pulse.timer"
echo ""
echo "Usage:"
echo "  disk-pulse status       # Preview reclaimable space"
echo "  disk-pulse ui --force   # Preview Quickshell popup anytime"
