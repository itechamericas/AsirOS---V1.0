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

## Technology Stack & What We Use to Build AsirOS

| Layer | Technology / Tool | Role in AsirOS 1.0 |
|---|---|---|
| **Base OS** | Ubuntu 26.04 LTS (`resolute`, `amd64`) | Upstream LTS kernel, glibc, systemd, and APT/DPKG package ecosystem |
| **Compositor & Display** | KWin 6 (Wayland + XWayland) & SDDM 0.21 | Wayland compositing, layer-shell surfaces, HiDPI scaling, and login greeter |
| **Desktop Shell (ADE)** | Qt 6.10 / QML + C++20 (`AsirOS 1.0` & `AsirDesign 1.0` modules) | Top bar, floating dock, universal launcher, Command Center, notifications, embedded PTY terminal |
| **System Bridge** | `/usr/libexec/asiros-system` (Python 3) & `/usr/libexec/asiros-launch` | Strict allow-listed bridge to `wpctl`, `nmcli`, `systemctl`, `loginctl`, `busctl`, `kscreen-doctor` |
| **Audio & Networking** | PipeWire, WirePlumber, NetworkManager, `systemd-resolved` (DoT) | Low-latency audio, Wi-Fi/Ethernet management, privacy-preserving DNS |
| **Software & Installer** | APT/DPKG, PackageKit, Flatpak, Polkit, Calamares | Native & Flatpak software management and graphical OS installation |
| **Native App Suite** | 14 Qt 6 / QML C++ apps (`applications/asir-*`) | Welcome, Files, Terminal, Settings, Store, Security, Monitor, Update, Connect, Disks, Backup, Editor, Diagnostics, Screenshot |
| **Rootfs & ISO Pipeline** | `mmdebstrap`, `dpkg-buildpackage`, `lintian`, `mksquashfs`, `xorriso`, GRUB (UEFI + BIOS) | Clean, isolated, reproducible rootfs, modular `.deb` packages, and hybrid bootable ISO |
| **Testing & Supply Chain** | QEMU/KVM, Python `unittest`, ShellCheck, CycloneDX 1.5 SBOM, Trivy/Grype | Automated verification, boot smoke tests, SBOM generation, and vulnerability scanning |

---

## Security, Privacy & Compliance Architecture (OWASP, GDPR, SOC 2)

AsirOS 1.0 is engineered with security, privacy, and auditability built into every layer:

- **OWASP Hardening**:
  - **Command-Injection Prevention**: `/usr/libexec/asiros-system` and `/usr/libexec/asiros-launch` enforce strict regex/allow-list validation and execute binaries directly via `argv` arrays (`shell=False`), never invoking a shell.
  - **Least Privilege & Zero Hardcoded Credentials**: Root and live-session passwords are locked; privileged operations use `polkit` (`pkexec`) with explicit user authentication.
  - **Defense in Depth**: AppArmor mandatory access control (`apparmor-profiles`, `apparmor-profiles-extra`), default-deny `nftables` workstation firewall, and hardened kernel `sysctl` defaults.
  - **Supply-Chain Integrity**: CycloneDX 1.5 SBOM (`.sbom.cdx.json`) generated for every ISO, SHA-256 checksums, `lintian` package gating, and `scripts/scan-iso-security.sh` (Trivy/Grype).
- **GDPR Privacy by Design & Default**:
  - **Zero Telemetry**: No analytics, crash-reporting beacons, or network lookups in the ADE shell, native apps, or Calamares installer.
  - **Data Protection at Rest & in Transit**: LUKS2 full-disk encryption support in the installer, `systemd-resolved` DNS-over-TLS, and NetworkManager MAC address randomization.
  - **Data Portability & Control**: Local-first user data with built-in `asir-backup` (`rsync`) export/restore and `asir-disks` storage visibility.
- **SOC 2 Trust Services Alignment (Security, Availability, Integrity, Confidentiality)**:
  - **Auditing & Monitoring**: `auditd` + `audispd-plugins` enabled for security event logging, paired with `asir-security` and `asir-diagnostics` (`journalctl` / `systemd-analyze`).
  - **Automated Patching**: `unattended-upgrades` enabled for timely security updates, surfaced in `asir-update`.
  - **Availability & Recovery**: Crash-recovering ADE shell launcher (`asiros-shell`), GRUB recovery boot entries, and isolated reproducible build scripts.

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

### 3. Build Your Own ISO From Source (Ubuntu Linux Host or VM)

#### Prerequisites

- An `x86_64` Ubuntu Linux host or VM (Ubuntu 24.04 LTS or 26.04 LTS) with `sudo` access and internet connectivity.
- At least **25 GB free disk space** on a native Linux (`ext4`) filesystem.
- Do not build inside OneDrive, NTFS, or network-mounted directories.

#### Step 1 — Clone the Source Code

```bash
git clone https://github.com/itechamericas/AsirOS---V1.0.git
cd AsirOS---V1.0
```

#### Step 2 — Install the Build Toolchain (One-Time Setup)

```bash
sudo ./scripts/setup-dev-env.sh
```

#### Step 3 — Build the Full Desktop ISO (Asir Desktop Environment + Native Apps)

Pass the environment variables explicitly with `sudo env` so `sudo` preserves them:

```bash
export ASIROS_BUILD_ROOT=/var/lib/asiros-build
export ASIROS_PROFILE=desktop
export ASIROS_UBUNTU_SUITE=resolute

# 1. Build native AsirOS Debian packages
./scripts/build-packages.sh

# 2. Construct the isolated AsirOS desktop root filesystem (compiles ADE shell + native Qt 6 apps)
sudo env ASIROS_BUILD_ROOT="${ASIROS_BUILD_ROOT}" \
         ASIROS_PROFILE="${ASIROS_PROFILE}" \
         ASIROS_UBUNTU_SUITE="${ASIROS_UBUNTU_SUITE}" \
         ./scripts/build-rootfs.sh

# 3. Assemble the hybrid UEFI/BIOS bootable ISO, checksums, manifest, and SBOM
sudo env ASIROS_BUILD_ROOT="${ASIROS_BUILD_ROOT}" \
         ASIROS_PROFILE="${ASIROS_PROFILE}" \
         ASIROS_UBUNTU_SUITE="${ASIROS_UBUNTU_SUITE}" \
         ./scripts/build-iso.sh
```

#### Alternative — Build the Minimal CLI ISO

To build a smaller headless CLI image instead of the full desktop, set `ASIROS_PROFILE=minimal`:

```bash
export ASIROS_BUILD_ROOT=/var/lib/asiros-build
export ASIROS_PROFILE=minimal
export ASIROS_UBUNTU_SUITE=resolute

./scripts/build-packages.sh
sudo env ASIROS_BUILD_ROOT="${ASIROS_BUILD_ROOT}" ASIROS_PROFILE=minimal ASIROS_UBUNTU_SUITE=resolute ./scripts/build-rootfs.sh
sudo env ASIROS_BUILD_ROOT="${ASIROS_BUILD_ROOT}" ASIROS_PROFILE=minimal ASIROS_UBUNTU_SUITE=resolute ./scripts/build-iso.sh
```

#### Step 4 — Locate and Verify the Output ISO

All build artifacts are written to `${ASIROS_BUILD_ROOT}/out/` (by default `/var/lib/asiros-build/out/`):

- `AsirOS-1.0-amd64.iso` — Hybrid UEFI + Legacy BIOS bootable & installable image
- `AsirOS-1.0-amd64.iso.sha256` — SHA-256 checksum
- `AsirOS-1.0-amd64.manifest` — Installed package manifest
- `AsirOS-1.0-amd64.buildinfo` — Build metadata
- `AsirOS-1.0-amd64.sbom.cdx.json` — CycloneDX 1.5 SBOM

Verify the checksum:

```bash
cd "${ASIROS_BUILD_ROOT}/out"
sha256sum -c AsirOS-1.0-amd64.iso.sha256
```

#### Step 5 — Boot and Test the ISO in QEMU/KVM

```bash
# Legacy BIOS boot
./scripts/test-qemu.sh --mode bios

# UEFI boot (OVMF)
./scripts/test-qemu.sh --mode uefi
```

You can also flash `AsirOS-1.0-amd64.iso` to a USB drive (for example with `dd`, Balena Etcher, or Rufus in DD mode) or attach it directly to a VM in Hyper-V, VirtualBox, VMware, or Proxmox.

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
