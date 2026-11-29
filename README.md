# FedoraPulse

Lightweight, **0 MB idle** Linux maintenance utilities for **Fedora / Wayland** with centered **Quickshell** popups.

## What It Does

### 1. `kernel-cleaner` — Smart Fedora Kernel Lifecycle Cleaner
- Watches `/usr/lib/modules` at **0 MB RAM** via `systemd --user` (`kernel-cleaner-watch.path`).
- Activates **only when 2 or more kernels are installed**.
- Prompts you via a centered Quickshell popup (`Y`/`N`) to reboot into the newly installed kernel, then asks after reboot to set it as default (`grubby`) and remove old kernels (`dnf remove`).
- Never removes the running kernel (`uname -r`) or `rescue` entries.

### 2. `disk-pulse` — Battery-Friendly Disk & Cache Guard
- Runs on **AC & DC** once every 24h (`Nice=19`, `IOSchedulingClass=idle`, `CPUSchedulingPolicy=batch`).
- Triggers a centered Quickshell popup **only** when reclaimable cache exceeds **2 GB** or `/` free space drops below **15%**.
- Strict allowlist (`dnf`, `journalctl >3d`, `thumbnails >7d`, `pip/npm >7d`, `Trash >7d`, `flatpak --unused`) with per-category checkboxes and a **3-day snooze** (`N` / `Esc`).

## Privacy & Security Model
- **Zero network calls, zero telemetry.**
- Never reads personal file contents or logs filenames.
- Least-privilege `sudoers` rules (`root:root 0755` binaries only; never stores passwords).

## Requirements
- **Fedora** (`dnf`, `rpm`, `grubby`, `systemd`)
- **Quickshell** (for Wayland centered popups; falls back to terminal if absent)

## Quick Install
```bash
git clone https://github.com/Moneyill6/FedoraPulse.git
cd FedoraPulse
sudo ./install.sh --all
```

Other options:
```bash
sudo ./install.sh            # Interactive selection
sudo ./install.sh --kernel   # Install only kernel-cleaner
sudo ./install.sh --disk     # Install only disk-pulse
sudo ./install.sh --uninstall
```

## Usage
```bash
kernel-cleaner status        # View running, default, and installed kernels
kernel-cleaner update        # Run dnf upgrade + handle kernel reboot flow
disk-pulse status            # Preview reclaimable cache sizes
disk-pulse ui --force        # Preview the Disk Pulse Quickshell popup
```
