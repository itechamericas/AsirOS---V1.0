# AsirOS 1.0

**AsirOS** is a modern, secure, high-performance GNU/Linux operating system derived from Ubuntu LTS, featuring full APT/DPKG and Debian/Ubuntu software compatibility, an enterprise-grade security architecture, a graphical installer, and the original **Asir Desktop Environment (ADE)** built on Qt 6, QML, and Wayland.

> **Final Deliverable:** `AsirOS-1.0-amd64.iso` (hybrid UEFI + Legacy BIOS bootable & installable image).

---

## Core Objectives

- **True Standalone Distribution**: Bootable and independently installable OS with its own root filesystem, branding, installer, repositories, desktop environment, native applications, and release lifecycle.
- **Full Ubuntu & Debian Ecosystem Compatibility**: Native `apt` and `dpkg`, Ubuntu LTS repositories, AsirOS signed repositories, Flatpak, AppImage, Docker/Podman, developer toolchains, and safe Debian package compatibility policies.
- **Asir Desktop Environment (ADE)**: Modular Qt 6 / QML + Wayland shell with floating dock, customizable taskbar, universal launcher, notification center, quick settings, window tiling, Light & Dark modes, custom accents, HiDPI, accessibility, and full LTR + RTL (English, Persian/Dari, Arabic) internationalization.
- **Security by Design**: AppArmor mandatory access control, nftables default-deny workstation firewall, LUKS2 full-disk encryption, Secure Boot & TPM 2.0 readiness, signed repositories & packages, kernel sysctl hardening, SBOM generation, and zero hardcoded credentials.
- **Automated & Isolated Builds**: Every build runs inside an isolated Ubuntu Server LTS build environment (never modifying the Windows or Linux development host) and is validated in QEMU/KVM.

---

## Repository Layout

```text
AsirOS/
├── base/            # Release metadata, package manifests, OS identity, APT config
├── kernel/          # Kernel baseline config, sysctl tuning, module blacklists
├── boot/            # GRUB (UEFI + BIOS), Plymouth boot theme, live-boot configs
├── desktop/         # Asir Desktop Environment (shell, compositor, dock, launcher, design-system)
├── applications/    # Native Qt6/QML AsirOS applications (Asir Welcome, Settings, Store, etc.)
├── packages/        # Native Debian source packages (asir-base, asir-branding, asir-desktop-meta)
├── repositories/    # APT repository layout, reprepro config, pin priorities
├── installer/       # Asir Installer (Calamares + Qt6 branding & module profiles)
├── security/        # Threat model, security architecture, AppArmor, nftables, sysctl, PAM/Polkit
├── networking/      # NetworkManager privacy defaults, systemd-resolved DoT config
├── services/        # systemd service units and presets
├── branding/        # Logos (SVG light/dark), iconography, brand identity guidelines
├── themes/          # Light & Dark mode theme tokens and palettes
├── wallpapers/      # Original AsirOS vector wallpapers (Dawn Light / Night Dark)
├── configurations/  # /etc/skel defaults, locale/i18n (en/fa/ar), accessibility profiles
├── infrastructure/  # Windows Hyper-V/WSL2 host provisioning & CI templates
├── scripts/         # Automated build, packaging, ISO generation, QEMU test & verification scripts
├── build/           # Local build staging (gitignored) & build config
├── tests/           # Unit tests (cross-platform) & QEMU boot smoke tests
├── docs/            # ADRs, hardware requirements, compatibility, ISO & testing guides
├── releases/        # Release manifest templates & verification checklists
├── ARCHITECTURE.md  # Complete system architecture
├── ROADMAP.md       # 10-phase roadmap with measurable acceptance criteria
├── PROJECT_STATUS.md# Live engineering milestone & blocker tracker
├── SECURITY.md      # Security policy & vulnerability disclosure
├── CONTRIBUTING.md  # Engineering & commit workflow
└── CHANGELOG.md     # Version history
```

---

## Quick Start

### 1. Verify Repository Integrity (Windows or Linux)

```bash
python scripts/verify-repo.py
python -m unittest discover -s tests/unit -v
```

### 2. Provision an Isolated Ubuntu LTS Build Environment (from Windows)

> **Important:** Never run Linux rootfs builds inside OneDrive or NTFS paths. All OS compilation and ISO assembly must execute on a native Linux ext4 filesystem inside **WSL2** or a **Hyper-V Ubuntu Server LTS VM**.

See [`docs/DEV_ENVIRONMENT.md`](docs/DEV_ENVIRONMENT.md) and run the helper script from an elevated PowerShell session when ready:

```powershell
# Inspect options (dry-run by default)
.\infrastructure\windows\provision-windows-host.ps1 -Mode Check
```

### 3. Build Milestone 1 (Minimal Bootable CLI ISO) Inside Ubuntu Build VM

```bash
# 1. Install build toolchain on Ubuntu Server LTS build host
sudo ./scripts/setup-dev-env.sh

# 2. Build native AsirOS Debian packages
./scripts/build-packages.sh

# 3. Construct isolated AsirOS root filesystem
sudo ./scripts/build-rootfs.sh

# 4. Assemble hybrid UEFI/BIOS bootable ISO + checksums + SBOM
sudo ./scripts/build-iso.sh

# 5. Boot and verify inside QEMU/KVM
./scripts/test-qemu.sh --mode uefi
```

---

## Documentation Index

- [`ARCHITECTURE.md`](ARCHITECTURE.md) — End-to-end operating system architecture
- [`ROADMAP.md`](ROADMAP.md) — Phases 1–10 roadmap and acceptance criteria
- [`PROJECT_STATUS.md`](PROJECT_STATUS.md) — Current environment audit, milestone tracking, and blockers
- [`SECURITY.md`](SECURITY.md) & [`security/THREAT_MODEL.md`](security/THREAT_MODEL.md) — Security policy, architecture, and STRIDE threat model
- [`docs/DEV_ENVIRONMENT.md`](docs/DEV_ENVIRONMENT.md) — Ubuntu Server LTS build host setup (Hyper-V / WSL2 / SSH)
- [`docs/HARDWARE_REQUIREMENTS.md`](docs/HARDWARE_REQUIREMENTS.md) — Build host and AsirOS target hardware specs
- [`docs/PACKAGE_COMPATIBILITY.md`](docs/PACKAGE_COMPATIBILITY.md) — Ubuntu & Debian package compatibility policy
- [`docs/ISO_BUILD_STRATEGY.md`](docs/ISO_BUILD_STRATEGY.md) — Hybrid UEFI/BIOS ISO build pipeline
- [`docs/QEMU_TESTING.md`](docs/QEMU_TESTING.md) — QEMU/KVM testing & automated smoke verification
- [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) — Asir Design System, light/dark modes, RTL/i18n, and accessibility
- [`docs/adr/`](docs/adr/) — Architecture Decision Records (ADRs)

---

## License

Original AsirOS build scripts, configurations, design assets, and native code are licensed under the [Apache License 2.0](LICENSE). Upstream Linux/Ubuntu/Qt/KDE components remain under their respective open-source licenses.
