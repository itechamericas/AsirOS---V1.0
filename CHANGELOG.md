# Changelog

All notable changes to AsirOS 1.0 and AsirOS ADE are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and Semantic Versioning.

## [Unreleased]

### Added — Standalone AsirOS ADE Distribution, Packaging & User Data Preservation
- **Dual-Product Architecture**: Shared codebase delivering both `AsirOS-1.0-amd64.iso` (complete OS) and standalone `AsirOS ADE` (natively installable desktop environment for supported Debian/Ubuntu distributions without modifying `/etc/os-release`, user accounts, SSH, network backends, or personal data).
- **Official Lifecycle Scripts**:
  - `install.sh` — Cross-distribution compatibility matrix (Ubuntu 26.04 `resolute`, Ubuntu 24.04 `noble`, Debian 13 `trixie`, Ubuntu/Debian derivatives mapped cleanly without repo mixing; safely rejects unsupported OS/architectures), `--check`, `--dry-run`, `--profile core|standard|full`, `--channel stable|beta`, `--no-reboot`, `--keep-display-manager`, `--local-debs`, `--apt-repo`, `--keyring`, HTTPS + SHA-256 + GPG signature verification, CLI-to-GUI display manager & boot target authorization prompts, and `/var/lib/asiros-ade/install-manifest.json` recording.
  - `update.sh` — Native APT-scoped ADE updater (`--check`, `--dry-run`, `--channel`) preserving all user data and desktop preferences.
  - `uninstall.sh` — Manifest-driven safe uninstaller removing only ADE-owned packages/sessions/repo configs without uncontrolled `apt autoremove`, preserving user accounts, `/home/*`, SSH, network settings, and other desktop environments, with explicit optional `--purge-config`.
- **OS-Preserving Native Debian Packages**:
  - Added standalone metapackages `asiros-ade-core`, `asiros-ade`, and `asiros-ade-full` (strictly independent of OS-replacing `asir-base` / `asir-branding`).
  - Added modular packages `asiros-compositor`, `asiros-dock`, `asiros-control-hub`, `asiros-workspaces`, `asiros-connect`, and populated payload files for `asiros-themes`, `asiros-icons`, `asiros-wallpapers`, and `asiros-session`.
  - Scoped ADE KWin defaults and MIME associations to `/usr/share/asiros/xdg/` via `XDG_CONFIG_DIRS` in `/usr/libexec/asiros-session` so existing KDE Plasma, GNOME, Cinnamon, and XFCE settings are never overwritten.
  - Updated `scripts/build-packages.sh` (`--ade-only` support) and `scripts/build-repo.sh` (publishes both `asir-*.deb` and `asiros-*.deb`, supports `--codename` and `--repo-url`).
- **Per-User XDG Settings & Host System Integration**:
  - Added `/usr/libexec/asiros-config-migrate` for XDG-compliant per-user config initialization and non-destructive migration (`~/.config/asiros/ade.conf`, `~/.local/share/asiros/`, `~/.cache/asiros/`, `~/.local/state/asiros/`).
  - Updated `AsirDesktop.qml` to store all theme, dock, and accessibility settings in XDG-compliant `${XDG_CONFIG_HOME}/asiros/ade.conf`.
  - Enhanced `/usr/libexec/asiros-system` with read-only `systemd-networkd` / `iproute2` interface detection (never replacing existing server/CLI network backends) and `standalone_ade` host OS detection.
  - Enhanced `/usr/libexec/asiros-launch` to respect `XDG_DATA_HOME` and all `XDG_DATA_DIRS` paths.
- **Documentation, CI & Release Engineering**:
  - Added `INSTALL.md`, `COMPATIBILITY.md`, updated `SECURITY.md`, `README.md`, `.github/workflows/ci.yml`, and added `.github/workflows/release-ade.yml`.
  - Added unit tests (`tests/unit/test_ade_distribution.py`) and Linux data-preservation integration test (`tests/integration/test_ade_install_preservation.sh`).

### Added — ADE Official Theme Engine, Configurable Dock, Command Center & About App
- Nine official themes in `AsirTheme.qml` (Aurora default, Pearl, Obsidian, Emerald, Sapphire, Sandstone, Crimson, Monochrome, Glass) with live preview cards in Settings > Appearance and Command Center cycling.
- Configurable dock (floating/attached, Compact/Standard/Large, hover magnification, tooltips), Command Center Smart Bluetooth / airplane mode / real display brightness slider, Spotlight inline calculator, live Konsole/Discover app auto-discovery, and About AsirOS ADE app.
- Standard Linux/KDE community applications (`dolphin`, `konsole`, `kate`, `plasma-discover`, `plasma-systemmonitor`, `spectacle`, `gwenview`, `ark`, `okular`, `epiphany-browser`, `htop`, `partitionmanager`, `ufw`) with BIOS offline `grub-gfxpayload-lists` installer fix, password-free `AsirLiveLock`, and universal emblem SVG logos.

### Added — Phase 3.5: Graphical Installer MVP (in progress)
- Calamares 3.3.5 graphical installer on the ISO, launched in a `cage` kiosk session by `asiros-installer.service`; "Install AsirOS 1.0" is now the default GRUB entry (Try AsirOS stays available; Serial Console remains entry index 2). Covers language, timezone, keyboard, erase-disk or manual partitioning (ext4 default, Btrfs option, optional LUKS2), full name, username, password (`libpam-pwquality`), computer name, AsirOS branding and slideshow.
- Live-to-installed transformation: `removeuser` runs before `users` so the new account gets uid 1000; `asiros-installer-target-setup` installs the firmware-matching GRUB package offline with `dpkg`, removes the live user, live sudoers, autologin drop-ins, installer files and live-only packages, and regenerates the machine ID and initramfs. ESP mounted with `umask=0077`; `/dev/pts` bind-mounted into the target.
- Fixes found by installing in QEMU: `fdisk` (sfdisk) is required by kpmcore or no disks are detected; `qml-module-qtquick2` is required by the slideshow; Calamares 3.3.5 matches mount options on `vfat`, not `efi`.
- `tests/smoke/qemu-install-test.py` (`make install-test`): drives the GUI over QMP with a random per-run password, installs onto a blank disk, boots the disk without the ISO, logs in as the created user and runs `guest-runtime-checks.sh` plus the new `guest-install-checks.sh`. ADR `docs/adr/0005-graphical-installer-mvp.md`.

### Verified — Phase 2 Milestone 1: Bootable CLI ISO (2026-12-16)
- `AsirOS-1.0-amd64.iso` builds end to end on the Ubuntu 26.04.1 LTS build VM and boots in QEMU/KVM: live shell verified (OS identity, APT/DPKG, nftables), and UEFI and Legacy BIOS boots reach the AsirOS login prompt.

### Added — Phase 1: Technical Foundation & Architecture (2026-12-15)
- Complete AsirOS 1.0 repository structure, documentation (`ARCHITECTURE.md`, `ROADMAP.md`, `PROJECT_STATUS.md`, `SECURITY.md`, ADRs `0001`–`0004`), security baseline, native Debian packages, Asir Design System, ADE QML shell, build pipeline, and verification suites.
