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
BIN_DEST="/usr/local/bin/kernel-cleaner"
SHARE_DIR="/usr/local/share/kernel-cleaner"
PROFILE_DEST="/etc/profile.d/kernel-cleaner.sh"
SUDOERS_DEST="/etc/sudoers.d/kernel-cleaner"
SYSTEMD_USER_DIR="/etc/systemd/user"
STATE_DIR="/var/lib/kernel-cleaner"

# 1. Install main binary owned by root (0755)
install -o root -g root -m 0755 "${SCRIPT_DIR}/kernel-cleaner" "$BIN_DEST"
echo "[+] Installed $BIN_DEST (root:root 0755)"

# 2. Install Quickshell QML popup (root:root 0644)
install -d -o root -g root -m 0755 "$SHARE_DIR"
install -o root -g root -m 0644 "${SCRIPT_DIR}/popup.qml" "${SHARE_DIR}/popup.qml"
echo "[+] Installed ${SHARE_DIR}/popup.qml"

# 3. Create state directory readable by user, writable by root
install -d -o root -g root -m 0755 "$STATE_DIR"
echo "[+] Created $STATE_DIR"

# 4. Install interactive login hook (terminal fallback)
install -o root -g root -m 0644 "${SCRIPT_DIR}/kernel-cleaner-login.sh" "$PROFILE_DEST"
echo "[+] Installed $PROFILE_DEST"

# 5. Install systemd --user units for zero-RAM kernel watch + login check
install -d -o root -g root -m 0755 "$SYSTEMD_USER_DIR"
install -o root -g root -m 0644 "${SCRIPT_DIR}/kernel-cleaner-watch.path" "${SYSTEMD_USER_DIR}/kernel-cleaner-watch.path"
install -o root -g root -m 0644 "${SCRIPT_DIR}/kernel-cleaner-watch.service" "${SYSTEMD_USER_DIR}/kernel-cleaner-watch.service"
echo "[+] Installed systemd user units in $SYSTEMD_USER_DIR"

# 4. Install scoped sudoers rule and validate with visudo before committing
TMP_SUDOERS="$(mktemp)"
trap 'rm -f "$TMP_SUDOERS"' EXIT

cat <<EOF > "$TMP_SUDOERS"
# Allow ${TARGET_USER} to run only the root-owned kernel-cleaner without a password
${TARGET_USER} ALL=(root) NOPASSWD: ${BIN_DEST}
EOF

chmod 0440 "$TMP_SUDOERS"
visudo -cf "$TMP_SUDOERS"

install -o root -g root -m 0440 "$TMP_SUDOERS" "$SUDOERS_DEST"
echo "[+] Validated and installed $SUDOERS_DEST for user: $TARGET_USER"

echo ""
echo "Installation complete!"
echo "Enable the zero-RAM user watcher (run as your normal user, NOT sudo):"
echo "  systemctl --user daemon-reload && systemctl --user enable --now kernel-cleaner-watch.path kernel-cleaner-watch.service"
echo ""
echo "Usage:"
echo "  kernel-cleaner update   # Update system, set new kernel default, prompt to reboot"
echo "  kernel-cleaner ui       # Test/show Quickshell popup when >=2 kernels exist"
echo "  kernel-cleaner status   # Check current & installed kernels"
