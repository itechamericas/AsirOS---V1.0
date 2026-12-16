# AsirOS 1.0 — System Architecture

**Version:** 1.0-alpha.0 (Phase 1 Foundation)  
**Target Architecture:** `x86_64` (`amd64`), with clean separation for future `arm64` enablement  
**Base Distribution:** Ubuntu LTS (Configurable suite; see [ADR-0001](docs/adr/0001-ubuntu-lts-baseline.md))  
**Desktop Environment:** Asir Desktop Environment (ADE) — Qt 6 / QML / Wayland  

---

## 1. Architectural Principles

1. **Proven Core, Original Experience**: Adopt battle-tested upstream Linux infrastructure (Linux kernel, systemd, APT/DPKG, Wayland, KWin, Mesa, PipeWire, NetworkManager, AppArmor, nftables, LUKS2) rather than reinventing low-level plumbing. Invest engineering focus in the Asir Desktop Environment, Asir Design System, native Qt 6 apps, security defaults, installer UX, and operational reliability.
2. **Strict Host/Build Isolation**: Every build runs inside an isolated Ubuntu Server LTS environment on a native Linux filesystem (`/var/lib/asiros-build`), never mutating the Windows host or Linux build machine.
3. **Full Ecosystem Compatibility**: Preserve native `apt` + `dpkg` workflows, Ubuntu LTS security repositories, Flatpak, AppImage, Docker/Podman, and developer toolchains without breaking ABI guarantees.
4. **Security by Design & Privacy by Default**: Default-deny inbound firewall, AppArmor enforcement, LUKS2 encryption option in installer, Secure Boot/TPM 2.0 readiness, signed APT metadata, zero hardcoded secrets, and strictly opt-in telemetry.
5. **Reproducible, Auditable Artifacts**: Every ISO build outputs deterministic package manifests, SHA-256 checksums, and a CycloneDX/SPDX Software Bill of Materials (SBOM).

---

## 2. Layered System Architecture

```text
+-----------------------------------------------------------------------------+
|  LAYER 6: Native Applications & Ecosystem                                   |
|  Asir Files | Terminal | Settings | Store | Security | Monitor | Welcome    |
|  Installer (Calamares+Qt6) | Ubuntu/Debian DEBs | Flatpak | AppImage | OCI  |
+-----------------------------------------------------------------------------+
|  LAYER 5: Asir Desktop Environment (ADE)                                    |
|  ADE Shell (Qt6/QML) | Floating Dock | Launcher | Quick Settings | Notif    |
|  Asir Design System (Light/Dark, RTL/LTR, HiDPI, Reduced Motion, WCAG AA)   |
+-----------------------------------------------------------------------------+
|  LAYER 4: Display, Graphics & Multimedia                                    |
|  Wayland Session | KWin Compositor | XWayland (Legacy) | Mesa / Vulkan      |
|  PipeWire (Audio/Video/ScreenCast) | WirePlumber | xdg-desktop-portal       |
+-----------------------------------------------------------------------------+
|  LAYER 3: System Services, Security & Networking                            |
|  systemd | D-Bus | Polkit | PAM | AppArmor | nftables | UPower | BlueZ      |
|  NetworkManager | systemd-resolved (DoT) | PackageKit / APT / Flatpak       |
+-----------------------------------------------------------------------------+
|  LAYER 2: Base OS & Package Foundation                                      |
|  Ubuntu LTS Base (glibc, coreutils, APT, DPKG) + AsirOS Signed Repository   |
|  Native Packages: asir-base, asir-branding, asir-keyring, asir-desktop-meta |
+-----------------------------------------------------------------------------+
|  LAYER 1: Kernel, Boot & Hardware Abstraction                               |
|  Ubuntu LTS Linux Kernel (HWE) | initramfs-tools / live-boot | Plymouth     |
|  GRUB2 (UEFI Secure Boot + Legacy BIOS) | LUKS2 / dm-crypt | TPM 2.0        |
+-----------------------------------------------------------------------------+
```

---

## 3. Subsystem Breakdown

### 3.1 Base Operating System (`base/`, `packages/`, `repositories/`)
- **Foundation**: Constructed via `mmdebstrap` (with `debootstrap` fallback) from signed Ubuntu LTS repositories (`main`, `restricted`, `universe`, `multiverse`, plus `-updates` and `-security`).
- **Ubuntu 24.04 LTS (`noble`) vs Ubuntu 26.04 LTS (`resolute`)**: Evaluated in [ADR-0001](docs/adr/0001-ubuntu-lts-baseline.md). The build configuration (`base/config/asir-release.env`) defaults to `noble` for Phase 2 CLI bootstrap compatibility with Ubuntu 24.04 build hosts and supports a clean promotion gate to `resolute` before Phase 4 ADE so ADE runs natively on upstream Qt 6.8+ and KWin 6 without carrying custom Qt6/KWin6 backports.
- **OS Identity**: Provided cleanly via `asir-base` and `asir-branding` native `.deb` packages supplying `/etc/os-release`, `/usr/lib/os-release`, `/etc/lsb-release`, `/etc/issue`, and `/etc/motd` while preserving `ID_LIKE=ubuntu debian` so Ubuntu/Debian installers and scripts detect compatibility accurately.
- **Package Compatibility**: Governed by [`docs/PACKAGE_COMPATIBILITY.md`](docs/PACKAGE_COMPATIBILITY.md) and [ADR-0003](docs/adr/0003-package-compatibility-strategy.md). Upstream Ubuntu repos remain primary; AsirOS signed APT repository uses controlled pinning (`Priority: 600` for `asir-*` packages only); Debian packages are never blindly mixed via `/etc/apt/sources.list` and are instead vetted, rebuilt against Ubuntu LTS, or run in isolated Debian containers (`distrobox`/Podman).

### 3.2 Kernel & Boot (`kernel/`, `boot/`)
- **Kernel**: Ubuntu LTS signed generic/HWE kernel (`linux-image-generic` / `linux-image-generic-hwe-*`) preserving Secure Boot shim chain and canonical security patching.
- **Bootloader**: Hybrid GRUB2 supporting both **UEFI (`x86_64-efi`, Secure Boot compatible via `shim-signed`)** and **Legacy BIOS (`i386-pc`)** on live ISO media (`xorriso`) and installed disks.
- **Boot Splash**: Plymouth with an original minimal AsirOS theme supporting smooth flicker-free modesetting (`quiet splash`) and LUKS2 passphrase prompts.
- **Kernel Hardening**: Managed via `/etc/sysctl.d/99-zz-asiros-hardening.conf` and `/etc/modprobe.d/asiros-blacklist.conf` (disabling legacy/uncommon network protocols and unsafe kernel exposure without breaking desktop or container workloads).

### 3.3 Security Architecture (`security/`)
- Full architecture in [`security/SECURITY_ARCHITECTURE.md`](security/SECURITY_ARCHITECTURE.md) and STRIDE analysis in [`security/THREAT_MODEL.md`](security/THREAT_MODEL.md).
- **Mandatory Access Control**: AppArmor enabled by default (`apparmor=1 security=apparmor`), shipping custom profiles for AsirOS services/apps alongside upstream Ubuntu profiles.
- **Firewall**: `nftables` enabled at boot with a stateful default-deny inbound / allow-outbound workstation ruleset (allowing DHCP, mDNS/local discovery selectively where configured, loopback, established/related traffic).
- **Storage Encryption**: LUKS2 (`aes-xts-plain64`, 512-bit key, Argon2id KDF) offered as a first-class option in Asir Installer, with TPM 2.0 auto-unlock (`systemd-cryptenroll`) planned for Phase 8.
- **Credential Storage**: `gnome-keyring` / `kwallet` / `freedesktop.org Secret Service` D-Bus API backed by PAM unlock.
- **Supply Chain**: GPG-signed APT repositories, signed `.deb` packages, automated SBOM generation (`syft` CycloneDX JSON), and vulnerability scanning (`trivy` / `grype`) in CI.

### 3.4 Networking & Core Services (`networking/`, `services/`)
- **NetworkManager**: Primary network stack supporting Ethernet, Wi-Fi (WPA3/Enterprise), VPN (WireGuard, OpenVPN, IPsec), WWAN, and Wi-Fi MAC randomization during scanning.
- **DNS**: `systemd-resolved` configured with DNS-over-TLS (`opportunistic` default, configurable to `strict`) and DNSSEC validation where network permits.
- **Service Management**: `systemd` with deterministic presets (`services/presets/90-asiros.preset`) ensuring predictable service state across live and installed systems.

### 3.5 Asir Desktop Environment (`desktop/`, `themes/`, `wallpapers/`, `branding/`)
- Evaluated in [ADR-0002](docs/adr/0002-desktop-compositor-and-ui-stack.md).
- **Compositor**: **KWin Wayland** (with XWayland on-demand) selected for mature multi-monitor HiDPI fractional scaling, Wayland protocol completeness (`wlr-layer-shell` / `plasma-shell`), GPU performance across Intel/AMD/NVIDIA, and long-term maintenance.
- **Shell & UI Toolkit**: Modular **Qt 6 + QML (QtQuick Controls 2 / Kirigami-inspired custom Asir Design System)** components:
  - `desktop/shell` — Top bar, desktop canvas, session manager integration, wallpaper renderer
  - `desktop/dock` — Floating application dock with pinning, previews, and auto-hide
  - `desktop/launcher` — Universal app + file + command search overlay
  - `desktop/notifications` — `org.freedesktop.Notifications` D-Bus daemon & drawer
  - `desktop/quick-settings` — PipeWire volume, brightness, Wi-Fi, Bluetooth, Power profiles, Theme toggle
  - `desktop/design-system` — Shared tokens (`tokens.json`), QML `AsirTheme` singleton, Light/Dark palettes, custom accents, reduced-motion, WCAG 2.1 AA contrast, and full **LTR + RTL** (`LayoutMirroring`) for English, Persian/Dari (`fa`), and Arabic (`ar`).

### 3.6 Native Applications (`applications/`)
All native apps share the Asir Design System and wrap proven engines rather than rewriting core logic:
- **Asir Files**: Qt6/QML file manager (KIO / GIO backend)
- **Asir Terminal**: Qt6/QML terminal (QTermWidget / KonsolePart backend)
- **Asir Settings**: Unified modular system configuration (NetworkManager, PipeWire, UPower, systemd-timedated/localed, AppArmor/nftables UI)
- **Asir Store**: Graphical frontend over APT (`PackageKit`/`python-apt`) + Flatpak (`libflatpak`) + AppImage registration
- **Asir Security**: Dashboard surfacing AppArmor status, nftables firewall rules, LUKS2/Secure Boot/TPM status, and security updates
- **Asir Monitor**: Real-time CPU, GPU, RAM, disk, network, and systemd process monitor
- **Asir Update**: Unattended/guided system updates with snapshot/rollback integration (Btrfs/Timeshift or Snapper when Btrfs is selected)
- **Asir Connect / Disks / Backup / Editor / Welcome / Diagnostics / Screenshot**: Purpose-built Qt6/QML interfaces over standard Linux backends (`nmcli`/DBus, `udisks2`, `borg`/`restic`, `KSyntaxHighlighting`, `journalctl`, `xdg-desktop-portal`).

### 3.7 Installer (`installer/`)
- **Asir Installer**: Built on **Calamares** (Qt 6 native) with custom AsirOS branding, streamlined step flow, LUKS2 full-disk encryption, UEFI/GPT + BIOS/MBR partitioning, Btrfs/ext4 selection, language/RTL selection (English, Persian/Dari, Arabic), timezone/keyboard, and zero hardcoded credentials (user account created during install or OEM first-boot via `Asir Welcome`).

### 3.8 Developer & Enterprise Capabilities Matrix

| Capability | Classification | Mechanism |
|---|---|---|
| Git, Python, GCC/LLVM, Rust, Node.js, Java, .NET | Native / Official Repos | APT + official upstream toolchains |
| Docker & Podman, Kubernetes CLI (`kubectl`/`helm`) | Native / Supported | Ubuntu repos + Docker official repo |
| VS Code, JetBrains IDEs | Third-Party Compatible | Official `.deb` / Flatpak |
| SSH, WireGuard, OpenVPN, IPsec | Native | OpenSSH + NetworkManager plugins |
| Active Directory / LDAP / Kerberos | Supported (Phase 8) | `realmd`, `sssd`, `krb5`, `adcli` |
| Enterprise CA Certificates | Native | `update-ca-certificates` + policy drop-ins |
| Microsoft Entra ID Auth | Experimental / Roadmap | `authd` (Ubuntu Entra ID broker) |
| Centralized MDM / Fleet Management | Roadmap (Post-1.0) | Ansible / FleetDM / Landscape-compatible |

---

## 4. Measurable Performance Targets (AsirOS 1.0)

*All metrics are design targets to be benchmarked in Phases 2, 4, 8, and 9 on standardized QEMU/KVM and bare-metal Intel/AMD test hardware. No claims of achievement will be made without recorded benchmark logs.*

| Metric | Target (Phase 2 CLI) | Target (Phase 10 Full ADE) |
|---|---|---|
| Cold Boot to Login (`systemd-analyze`) | <= 12 s (NVMe/KVM) | <= 18 s (NVMe) |
| Idle RAM Consumption (Post-Login) | <= 250 MiB | <= 900 MiB |
| Idle CPU Utilization (30 s average) | <= 1.0% | <= 2.0% |
| ADE Compositor Frame Pacing | N/A | 60+ FPS (zero dropped frames on 1080p/4K Intel/AMD) |
| Native App Cold Launch (Asir Terminal/Files) | N/A | <= 500 ms |
| Live ISO Size (`AsirOS-1.0-amd64.iso`) | <= 750 MiB (CLI M1) | <= 2.8 GiB (Full Desktop) |

---

## 5. Build & Verification Architecture

```text
[Windows 11 Dev Host] --(Git / SSH)--> [Isolated Ubuntu LTS Build VM (ext4)]
                                                |
                         1. scripts/build-packages.sh  --> native .deb packages
                         2. scripts/build-rootfs.sh    --> mmdebstrap + overlays + hardening
                         3. scripts/build-iso.sh       --> squashfs + GRUB UEFI/BIOS + xorriso
                                                |
                         Outputs: AsirOS-1.0-amd64.iso + .sha256 + .manifest + .sbom.json
                                                |
                         4. scripts/test-qemu.sh       --> QEMU/KVM UEFI + BIOS boot verification
```

See [`docs/ISO_BUILD_STRATEGY.md`](docs/ISO_BUILD_STRATEGY.md) and [`docs/QEMU_TESTING.md`](docs/QEMU_TESTING.md) for implementation details.
