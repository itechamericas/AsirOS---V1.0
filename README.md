# AsirOS 1.0 & AsirOS ADE

**AsirOS** delivers **two products from one shared codebase**:

1. **AsirOS V1.0 — Complete Operating System (`AsirOS-1.0-amd64.iso`)**: A standalone, hybrid UEFI + Legacy BIOS bootable and installable GNU/Linux operating system built on Ubuntu 26.04 LTS (`resolute`), featuring full APT/DPKG compatibility, enterprise-grade security hardening, a Calamares graphical installer, and the original **Asir Desktop Environment (ADE)**.
2. **AsirOS ADE — Standalone Desktop Environment**: An independently installable native Linux graphical desktop environment (Qt 6 / QML + KWin 6 Wayland) for supported Debian and Ubuntu-based systems. Install ADE on your existing Linux system **without reinstalling your OS or touching your user accounts, files, SSH, applications, or settings**.

---

## Install AsirOS ADE on an Existing Debian / Ubuntu System

Inspect the installer first, check compatibility, and install natively:

```bash
curl -fsSL https://raw.githubusercontent.com/itechamericas/AsirOS---V1.0/main/install.sh -o install.sh
bash install.sh --check
bash install.sh
```

Until a signed release is published, `install.sh` builds the ADE packages on your machine from the source code and installs them with APT. AsirOS already includes ADE; to update it (on AsirOS or any system where ADE is installed), run `bash install.sh --update` and log in again.

- **Preserves your OS**: Never alters `/etc/os-release`, kernel, hostname, GRUB, SSH, firewall, or network backend (`NetworkManager` / `systemd-networkd`).
- **Preserves your accounts & files**: Uses your existing Linux username, password (PAM/NSS), UID/GID, and home directory directly. Never creates predefined users or copies your files.
- **Per-user XDG settings**: Independent ADE preferences stored in `~/.config/asiros/` without overwriting GNOME, KDE Plasma, Cinnamon, or XFCE settings.
- **Safe updates & removal**: Update via `bash update.sh` or uninstall cleanly via `bash uninstall.sh` (retains user data and shared dependencies).

See [`INSTALL.md`](INSTALL.md) for integrity verification, offline/local package installs, CLI-to-GUI setup, and profiles (`core`, `standard`, `full`), and [`COMPATIBILITY.md`](COMPATIBILITY.md) for the verified OS and architecture matrix.

---

## Core Objectives

- **Two Products, One Codebase**: Full bootable OS (`AsirOS-1.0-amd64.iso`) and standalone OS-preserving desktop environment (`asiros-ade-core`, `asiros-ade`, `asiros-ade-full`).
- **Full Ubuntu & Debian Ecosystem Compatibility**: Native `apt` and `dpkg`, Ubuntu/Debian repositories (never mixed), signed AsirOS APT repositories, Flatpak, Snap, AppImage, and standard Linux community applications.
- **Asir Desktop Environment (ADE)**: Modular Qt 6 / QML + KWin 6 Wayland shell with frosted-glass top bar, configurable floating dock, live universal launcher with inline calculator, Command Center (audio, brightness, Wi-Fi, Smart Bluetooth, airplane mode, power profiles), Network Administrative Center, UFW Firewall GUI, nine official themes (Asir Aurora, Pearl, Obsidian, Emerald, Sapphire, Sandstone, Crimson, Monochrome, Glass), HiDPI, accessibility, and full LTR + RTL (English, Persian/Dari, Arabic) support.
- **Security & Privacy by Design**: AppArmor MAC, `nftables`/UFW firewall, LUKS2 full-disk encryption, HTTPS + SHA-256 + GPG-signed releases and APT repositories, CycloneDX 1.5 SBOM, strict allow-listed system bridge (`shell=False`), zero hardcoded credentials, and strictly zero telemetry.
- **Automated & Isolated Builds**: Every build runs inside an isolated Ubuntu/Debian build environment and is validated with automated unit, data-preservation, and QEMU/KVM smoke tests.

---

## Technology Stack

| Layer | Technology / Tool | Role in AsirOS 1.0 & ADE |
|---|---|---|
| **Base OS Foundation** | Ubuntu 26.04 LTS (`resolute`, `amd64`) + Ubuntu 24.04 (`noble`) & Debian 13 (`trixie`) ADE targets | Upstream kernel, glibc, systemd, PAM/NSS, and native APT/DPKG ecosystem |
| **Compositor & Display** | KWin 6 (Wayland + XWayland) & SDDM / existing compatible DM | Wayland compositing, layer-shell surfaces, HiDPI scaling, and standard Linux login |
| **Desktop Shell (ADE)** | Qt 6 / QML + C++20 (`AsirOS 1.0` & `AsirDesign 1.0`) | Top bar, configurable dock, live app launcher, Command Center, notifications, 9 official themes |
| **System Bridge** | `/usr/libexec/asiros-system` (Python 3), `/usr/libexec/asiros-launch`, `/usr/libexec/asiros-config-migrate` | Strict allow-listed bridge to `wpctl`, `nmcli`, `ip`/`systemd-networkd`, `bluetoothctl`, `ufw` (`pkexec`), `brightnessctl`, `systemctl`, `loginctl`, `busctl` |
| **Audio & Networking** | PipeWire, WirePlumber, NetworkManager or preserved `systemd-networkd` | Low-latency audio and non-destructive system networking |
| **Applications** | Standard Linux/KDE community apps + automatic XDG app discovery | Konsole, Dolphin, Kate, Discover (APT + Flatpak), System Monitor, Spectacle, Epiphany, htop, Partition Manager, plus any installed APT/Flatpak/Snap/AppImage app |
| **Packaging & ISO Pipeline** | `dpkg-buildpackage`, `lintian`, `reprepro`, `mmdebstrap`, `mksquashfs`, `xorriso`, GRUB (UEFI + BIOS) | Modular OS-preserving ADE `.deb` packages, signed APT repos, and hybrid bootable ISO |
| **Testing & Supply Chain** | Python `unittest`, ShellCheck, data-preservation integration suite, QEMU/KVM, CycloneDX 1.5 SBOM, Trivy/Grype | Automated verification, checksum-asserted data preservation, boot tests, and CVE scanning |

---

## Repository Layout

```text
AsirOS/
├── install.sh       # Official standalone AsirOS ADE installer (OS/data preserving)
├── update.sh        # Safe native APT updater for installed ADE packages
├── uninstall.sh     # Manifest-driven safe uninstaller (preserves users & data)
├── INSTALL.md       # Complete installation, verification & CLI-to-GUI guide
├── COMPATIBILITY.md # Verified Debian/Ubuntu/derivative & architecture matrix
├── SECURITY.md      # Supply-chain & OS security policy + vulnerability disclosure
├── CHANGELOG.md     # Version history
├── base/            # Release metadata, package manifests, OS identity, APT config
├── boot/            # GRUB (UEFI + BIOS), Plymouth boot theme, live-boot configs
├── desktop/         # Asir Desktop Environment (shell, compositor, session, design-system)
├── applications/    # Native Qt6/QML application sources & manifests
├── packages/        # Native Debian packages (asiros-ade*, modular ADE, and ISO asir-base/branding)
├── repositories/    # Signed APT repository config (reprepro) & pin priorities
├── installer/       # Calamares graphical OS installer (ISO only)
├── security/        # Threat model, AppArmor, nftables, sysctl, PAM/Polkit
├── networking/      # NetworkManager privacy defaults & systemd-resolved DoT (ISO)
├── services/        # systemd units and presets
├── branding/        # Universal emblem SVG logos (light/dark)
├── themes/          # Light & Dark theme token palettes
├── wallpapers/      # Original AsirOS vector wallpapers
├── scripts/         # Build, packaging, repo signing, ISO, QEMU & verification scripts
├── tests/           # Cross-platform unit tests, data-preservation tests & QEMU smoke tests
└── docs/            # ADRs, hardware requirements, compatibility, ISO & testing guides
```

---

## Quick Start (Developers & ISO Builders)

### 1. Verify Repository Integrity & Unit Tests (Windows or Linux)

```bash
python scripts/verify-repo.py
python -m unittest discover -s tests/unit -v
```

### 2. Build Standalone ADE Debian Packages (Linux)

```bash
export ASIROS_BUILD_ROOT=/var/lib/asiros-build
./scripts/build-packages.sh --ade-only
```

### 3. Build Complete AsirOS V1.0 Desktop ISO (Ubuntu 26.04 LTS Build Host/VM)

> **Important:** Never run Linux rootfs builds inside OneDrive or NTFS paths. Execute on a native Linux `ext4` filesystem with at least 25 GB free space.

```bash
sudo ./scripts/setup-dev-env.sh

export ASIROS_BUILD_ROOT=/var/lib/asiros-build
export ASIROS_PROFILE=desktop
export ASIROS_UBUNTU_SUITE=resolute

./scripts/build-packages.sh
sudo env ASIROS_BUILD_ROOT="${ASIROS_BUILD_ROOT}" ASIROS_PROFILE=desktop ASIROS_UBUNTU_SUITE=resolute ./scripts/build-rootfs.sh
sudo env ASIROS_BUILD_ROOT="${ASIROS_BUILD_ROOT}" ASIROS_PROFILE=desktop ASIROS_UBUNTU_SUITE=resolute ./scripts/build-iso.sh
```

Output artifacts are written to `${ASIROS_BUILD_ROOT}/out/` (`AsirOS-1.0-amd64.iso`, `.sha256`, `.manifest`, `.buildinfo`, `.sbom.cdx.json`).

---

## Documentation Index

- [`INSTALL.md`](INSTALL.md) — Standalone ADE & Full ISO installation, verification, update, and removal guide
- [`COMPATIBILITY.md`](COMPATIBILITY.md) — Release-specific OS, architecture, display manager, and network compatibility matrix
- [`SECURITY.md`](SECURITY.md) & [`security/THREAT_MODEL.md`](security/THREAT_MODEL.md) — Security policy, supply chain, and STRIDE threat model
- [`ARCHITECTURE.md`](ARCHITECTURE.md) — End-to-end system architecture
- [`ROADMAP.md`](ROADMAP.md) & [`PROJECT_STATUS.md`](PROJECT_STATUS.md) — Roadmap and milestone tracker
- [`docs/DEV_ENVIRONMENT.md`](docs/DEV_ENVIRONMENT.md) — Build host setup (Hyper-V / WSL2 / SSH)
- [`docs/ISO_BUILD_STRATEGY.md`](docs/ISO_BUILD_STRATEGY.md) & [`docs/QEMU_TESTING.md`](docs/QEMU_TESTING.md) — ISO build & QEMU/KVM testing

---

## License

Original AsirOS build scripts, installers, configurations, design assets, and native code are licensed under the [Apache License 2.0](LICENSE). See [`NOTICE`](NOTICE) for attribution and third-party notices. Upstream Linux, Ubuntu, Debian, Qt, and KDE components remain under their respective open-source licenses.
