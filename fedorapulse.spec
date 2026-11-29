Name:           fedorapulse
Version:        1.0.0
Release:        1%{?dist}
Summary:        Zero-RAM Fedora/Wayland kernel and disk maintenance popups
License:        MIT
URL:            https://github.com/Moneyill6/FedoraPulse
Source0:        %{url}/archive/refs/heads/main.tar.gz
BuildArch:      noarch

BuildRequires:  systemd-rpm-macros
Requires:       bash
Requires:       dnf
Requires:       grubby
Requires:       sudo
Requires:       systemd
Recommends:     quickshell

%description
FedoraPulse provides two lightweight, 0 MB idle maintenance tools for
Fedora and Wayland with centered Quickshell popups:
- kernel-cleaner: Two-phase kernel lifecycle cleaner (prompts to reboot into
  a newly installed kernel, then confirms post-reboot to remove old kernels).
- disk-pulse: Battery-friendly (AC & DC) cache, browser, junk, and orphan
  package guard with per-category checkboxes and a 3-day snooze.

%prep
%autosetup -n FedoraPulse-main

%install
# Binaries
install -Dpm 0755 kernel-cleaner/kernel-cleaner %{buildroot}%{_bindir}/kernel-cleaner
install -Dpm 0755 disk-pulse/disk-pulse         %{buildroot}%{_bindir}/disk-pulse
install -Dpm 0755 disk-pulse/disk-pulse-root    %{buildroot}%{_bindir}/disk-pulse-root

# Quickshell QML popups
install -Dpm 0644 kernel-cleaner/popup.qml %{buildroot}%{_datadir}/kernel-cleaner/popup.qml
install -Dpm 0644 disk-pulse/popup.qml     %{buildroot}%{_datadir}/disk-pulse/popup.qml

# Profile login hook (adjust /usr/local/bin -> /usr/bin)
install -Dpm 0644 kernel-cleaner/kernel-cleaner-login.sh %{buildroot}%{_sysconfdir}/profile.d/kernel-cleaner.sh
sed -i 's|/usr/local/bin|%{_bindir}|g' %{buildroot}%{_sysconfdir}/profile.d/kernel-cleaner.sh

# Systemd user units (adjust /usr/local/bin -> /usr/bin)
install -Dpm 0644 kernel-cleaner/kernel-cleaner-watch.path    %{buildroot}%{_userunitdir}/kernel-cleaner-watch.path
install -Dpm 0644 kernel-cleaner/kernel-cleaner-watch.service %{buildroot}%{_userunitdir}/kernel-cleaner-watch.service
install -Dpm 0644 disk-pulse/disk-pulse.service               %{buildroot}%{_userunitdir}/disk-pulse.service
install -Dpm 0644 disk-pulse/disk-pulse.timer                 %{buildroot}%{_userunitdir}/disk-pulse.timer
sed -i 's|/usr/local/bin|%{_bindir}|g' %{buildroot}%{_userunitdir}/*.service

# Scoped sudoers rule for wheel admins
install -d -m 0750 %{buildroot}%{_sysconfdir}/sudoers.d
cat << 'EOF' > %{buildroot}%{_sysconfdir}/sudoers.d/fedorapulse
# Allow wheel group members to run only root-owned FedoraPulse helpers
%wheel ALL=(root) NOPASSWD: %{_bindir}/kernel-cleaner, %{_bindir}/disk-pulse-root
EOF
chmod 0440 %{buildroot}%{_sysconfdir}/sudoers.d/fedorapulse

# State directory
install -d -m 0755 %{buildroot}%{_sharedstatedir}/kernel-cleaner

%files
%license LICENSE
%doc README.md
%{_bindir}/kernel-cleaner
%{_bindir}/disk-pulse
%{_bindir}/disk-pulse-root
%{_datadir}/kernel-cleaner/popup.qml
%{_datadir}/disk-pulse/popup.qml
%{_sysconfdir}/profile.d/kernel-cleaner.sh
%{_userunitdir}/kernel-cleaner-watch.path
%{_userunitdir}/kernel-cleaner-watch.service
%{_userunitdir}/disk-pulse.service
%{_userunitdir}/disk-pulse.timer
%attr(0440,root,root) %config(noreplace) %{_sysconfdir}/sudoers.d/fedorapulse
%dir %{_sharedstatedir}/kernel-cleaner

%changelog
* Sun Nov 29 2026 Moneyill6 <Moneyill6@users.noreply.github.com> - 1.0.0-1
- Initial FedoraPulse RPM package (kernel-cleaner + disk-pulse)
