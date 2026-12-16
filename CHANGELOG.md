# Changelog

All notable changes to AsirOS 1.0 are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and Semantic Versioning.

## [Unreleased]

### Planned — Phase 3.5: Graphical Installer MVP
- New roadmap phase between Phase 3 and Phase 4: install AsirOS to disk from the ISO through a graphical Calamares installer. The user chooses language, keyboard, timezone and disk, and creates their own account and password. Acceptance criteria are in `ROADMAP.md`. Phase 7 now covers polishing this installer.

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
