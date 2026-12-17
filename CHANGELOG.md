# Changelog

All notable changes to AsirOS 1.0 are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and Semantic Versioning.

## [Unreleased]

### Added — Phase 3.5: Graphical Installer MVP (in progress)
- Calamares 3.3.5 graphical installer on the ISO, launched in a `cage` kiosk session by `asiros-installer.service`; "Install AsirOS 1.0" is now the default GRUB entry (Try AsirOS stays available; Serial Console remains entry index 2). Covers language, timezone, keyboard, erase-disk or manual partitioning (ext4 default, Btrfs option, optional LUKS2), full name, username, password (`libpam-pwquality`), computer name, AsirOS branding and slideshow.
- Live-to-installed transformation: `removeuser` runs before `users` so the new account gets uid 1000; `asiros-installer-target-setup` installs the firmware-matching GRUB package offline with `dpkg`, removes the live user, live sudoers, autologin drop-ins, installer files and live-only packages, and regenerates the machine ID and initramfs. ESP mounted with `umask=0077`; `/dev/pts` bind-mounted into the target.
- Fixes found by installing in QEMU: `fdisk` (sfdisk) is required by kpmcore or no disks are detected; `qml-module-qtquick2` is required by the slideshow; Calamares 3.3.5 matches mount options on `vfat`, not `efi`.
- `tests/smoke/qemu-install-test.py` (`make install-test`): drives the GUI over QMP with a random per-run password, installs onto a blank disk, boots the disk without the ISO, logs in as the created user and runs `guest-runtime-checks.sh` plus the new `guest-install-checks.sh`. ADR `docs/adr/0005-graphical-installer-mvp.md`.
- Verified so far (QEMU/KVM, UEFI): a manual GUI erase-disk install completed, booted from disk, and the created user logged in; on that system the live user was gone, root locked, no autologin or passwordless `sudo`, `sudo` asked for the password, and the Phase 3 runtime checks passed 17/17. The automated test, on the ISO with all fixes, completed the GUI install, booted from disk and logged in as the created user. Not yet verified: the automated post-login checks, BIOS, LUKS2, Btrfs, physical hardware, CI.

### Verified — Phase 2 Milestone 1: Bootable CLI ISO (2026-12-16)
- `AsirOS-1.0-amd64.iso` builds end to end on the Ubuntu 26.04.1 LTS build VM and boots in QEMU/KVM: live shell verified (OS identity, APT/DPKG, nftables), and UEFI and Legacy BIOS boots reach the AsirOS login prompt.
- Fixes during Milestone 1: lintian-clean `asir-base` (FHS interpreter path, documented APT pin override); BIOS bootloader built as `i386-pc-eltorito` to fit GRUB's core size limit; rootfs now fails fast when the live user cannot be created (missing `netdev` group, `set -e` leak); smoke test rewritten with direct kernel boot and firmware login checks.

### Added — Phase 1: Technical Foundation & Architecture (2026-12-15)
- Complete AsirOS 1.0 repository structure covering base OS, kernel, boot, ADE desktop, native applications, Debian packages, repositories, installer, security, networking, services, branding, themes, wallpapers, configurations, infrastructure, scripts, tests, and documentation.
- Core architectural documentation: `ARCHITECTURE.md`, `ROADMAP.md`, `PROJECT_STATUS.md`, `SECURITY.md`, `CONTRIBUTING.md`, `LICENSE`.
- Four foundational Architecture Decision Records (`docs/adr/0001`–`0004`) evaluating Ubuntu 24.04 LTS vs 26.04 LTS, Qt 6/QML/KWin Wayland desktop stack, Ubuntu/Debian package compatibility, and isolated `mmdebstrap` + `xorriso` ISO build pipeline.
- Security architecture (`security/SECURITY_ARCHITECTURE.md`), STRIDE threat model (`security/THREAT_MODEL.md`), default workstation `nftables` firewall ruleset, hardened kernel `sysctl` profile, AppArmor policy baseline, PAM/Polkit hardening templates, and SBOM generation workflow.
- Base OS identity (`os-release`, `lsb-release`, `issue`, `motd`), package manifests, APT pinning/compatibility rules, NetworkManager privacy defaults, and systemd presets.
- Native Debian source packages: `asir-base` and `asir-branding`, plus `asir-desktop-meta` skeleton.
- Asir Design System (`desktop/design-system/`) with Light/Dark design tokens JSON, reusable Qt 6/QML `AsirTheme` singleton, typography/spacing/accessibility/RTL (English, Persian/Dari, Arabic) standards, SVG logos, and original vector wallpapers.
- Initial Qt 6/QML scaffolds for ADE Desktop Shell (`desktop/shell/`) and `Asir Welcome` (`applications/asir-welcome/`).
- Full build automation pipeline: `scripts/setup-dev-env.sh`, `scripts/build-packages.sh`, `scripts/build-rootfs.sh`, `scripts/build-iso.sh`, `scripts/test-qemu.sh`, `scripts/verify-repo.py`, `infrastructure/windows/provision-windows-host.ps1`, `Makefile`, and GitHub Actions CI workflow.
- Cross-platform Python unit test suite (`tests/unit/`) validating repository integrity, manifests, design tokens, Debian packaging metadata, and security configurations, plus QEMU boot smoke-test harness (`tests/smoke/`).
