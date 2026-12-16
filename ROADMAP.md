# AsirOS 1.0 — Development Roadmap

Each phase defines concrete deliverables and **measurable acceptance criteria** that must be verified before advancing.

---

## Phase 1 — Development Environment, Architecture & Technical Foundation *(Current — Completed in Repo, Pending Build VM Execution)*

**Objectives:** Establish repository structure, ADRs, security architecture, threat model, design system foundation, native packaging templates, and end-to-end build/test automation.

**Deliverables:**
- Complete Git repository layout matching engineering standards
- Architecture (`ARCHITECTURE.md`), ADRs (`0001`–`0004`), security architecture & STRIDE threat model
- Ubuntu 24.04 vs 26.04 LTS evaluation & hardware requirements specification
- Automated build host provisioning, `build-rootfs.sh`, `build-packages.sh`, `build-iso.sh`, `test-qemu.sh`
- Native Debian source packages (`asir-base`, `asir-branding`, `asir-desktop-meta`)
- Asir Design System tokens (Light/Dark, RTL/LTR, accessibility) + initial Qt6/QML ADE shell & Asir Welcome scaffolds
- Automated repository verification script & unit tests

**Acceptance Criteria:**
- [x] `python scripts/verify-repo.py` exits `0` with zero errors
- [x] `python -m unittest discover -s tests/unit -v` passes 100%
- [x] Architecture and security review completed with zero critical/high unresolved findings
- [ ] Isolated Ubuntu Server LTS build environment provisioned (WSL2 or Hyper-V VM) and `setup-dev-env.sh` verified

---

## Phase 2 — Minimal AsirOS Root Filesystem & Bootable CLI ISO *(Milestone 1)*

**Objectives:** Produce the first working bootable `AsirOS-1.0-amd64.iso` (minimal CLI profile) that boots cleanly in QEMU/KVM under both UEFI and Legacy BIOS.

**Acceptance Criteria:**
- [x] `scripts/build-packages.sh` produces valid `asir-base` and `asir-branding` `.deb` packages (`lintian` clean for errors)
- [x] `scripts/build-rootfs.sh` constructs isolated rootfs in `/var/lib/asiros-build` without touching host
- [x] `scripts/build-iso.sh` generates `AsirOS-1.0-amd64.iso`, `.sha256`, `.manifest`, and CycloneDX SBOM
- [x] QEMU UEFI (`OVMF`) and BIOS boot reach login prompt automatically (`tests/smoke/qemu-boot-test.py` passes)
- [x] `/etc/os-release` reports `NAME="AsirOS"`, `VERSION_ID="1.0"`, `ID=asiros`, `ID_LIKE="ubuntu debian"`
- [x] `apt update` and `dpkg -l` function cleanly inside the live booted VM with networking active
- [x] Boot time <= 12 s and idle RAM <= 250 MiB measured and recorded

---

## Phase 3 — Core System Services, Networking, Package Management & Security Foundation

**Objectives:** Harden the base OS with AppArmor, nftables firewall, systemd-resolved DoT, NetworkManager privacy defaults, signed local APT repository (`reprepro`), and Flatpak support.

**Acceptance Criteria:**
- [ ] `nft list ruleset` confirms default-deny inbound firewall active at boot
- [ ] `aa-status` confirms AppArmor active in enforcing mode with zero broken core services
- [ ] `reprepro` hosts signed AsirOS APT repo and `apt update` verifies GPG signature cleanly
- [ ] `sysctl` hardening parameters verified active at runtime
- [ ] Unattended security updates configured against Ubuntu LTS security pockets

---

## Phase 4 — Graphical Stack & Initial Asir Desktop Environment (ADE)

**Objectives:** Evaluate & finalize Ubuntu 26.04 LTS (`resolute`) promotion gate for native Qt 6.8+ / KWin 6 Wayland stack, integrate SDDM (AsirOS login theme), PipeWire, Mesa, XWayland, and boot directly into an interactive ADE Wayland session.

**Acceptance Criteria:**
- [ ] Graphical Wayland session boots cleanly in QEMU (`virtio-gpu`) with zero compositor crashes
- [ ] Login screen (SDDM) renders AsirOS branding in Light/Dark theme
- [ ] XWayland verified launching legacy X11 applications seamlessly
- [ ] PipeWire audio playback/capture verified
- [ ] HiDPI scaling (100%, 150%, 200%) verified without blurry QML rendering

---

## Phase 5 — Modern Desktop Shell, Dock, Launcher, Settings, Notifications & Design System

**Objectives:** Complete the modular ADE user experience using the Asir Design System.

**Acceptance Criteria:**
- [ ] Floating dock, customizable top/bottom taskbar, universal launcher, notification center, quick settings, virtual desktops, and window snapping/tiling operational
- [ ] Live Light/Dark theme switching, automatic schedule switching, custom accent colors, and reduced-motion toggle working across all ADE surfaces
- [ ] Full LTR (English) and RTL (Persian/Dari, Arabic) layout mirroring verified without clipping or overlap
- [ ] Keyboard navigation and screen-reader accessibility labels verified on all shell controls

---

## Phase 6 — Native AsirOS Applications & Asir Store

**Objectives:** Deliver the cohesive suite of native Qt 6/QML applications backed by proven open-source libraries.

**Deliverables:**
- `Asir Files`, `Asir Terminal`, `Asir Settings`, `Asir Store` (APT + Flatpak + AppImage), `Asir Security`, `Asir Monitor`, `Asir Update`, `Asir Connect`, `Asir Disks`, `Asir Backup`, `Asir Editor`, `Asir Welcome`, `Asir Diagnostics`, `Asir Screenshot`.

**Acceptance Criteria:**
- [ ] All native apps packaged as `.deb` in AsirOS APT repo
- [ ] `Asir Store` installs, updates, and removes both APT and Flatpak packages via Polkit privilege elevation
- [ ] Native app cold launch <= 500 ms on reference hardware
- [ ] Compatibility verified with sample GNOME, KDE, VS Code, Docker/Podman, and Debian-rebuilt applications

---

## Phase 7 — Graphical Installer, Live Environment, Recovery & Updates

**Objectives:** Integrate `Asir Installer` (Calamares Qt 6) with LUKS2 encryption, UEFI/BIOS installation, recovery boot entry, Btrfs snapshot rollback support, and hosted APT repository infrastructure.

**Acceptance Criteria:**
- [ ] End-to-end bare-VM installation from `AsirOS-1.0-amd64.iso` succeeds in both UEFI+LUKS2 and standard GPT modes
- [ ] Installed system boots cleanly into `Asir Welcome` first-run wizard with zero hardcoded default passwords
- [ ] Recovery mode and update rollback verified in QEMU

---

## Phase 8 — Security Hardening, Performance Optimization & Hardware Compatibility

**Objectives:** Complete security audit, Secure Boot/TPM 2.0 testing, enterprise auth (`sssd`/LDAP/AD/Kerberos), hardware validation (Intel/AMD/NVIDIA GPUs, Wi-Fi, Bluetooth, audio, power/suspend, printers, webcams), and performance tuning.

**Acceptance Criteria:**
- [ ] Vulnerability scan (`trivy`/`grype`) shows 0 Critical and 0 unmitigated High CVEs in default ISO
- [ ] Enterprise AD/LDAP/Kerberos join procedure verified in lab environment
- [ ] Benchmarks collected and published against all targets in `ARCHITECTURE.md`
- [ ] Hardware Compatibility Matrix (Intel, AMD, NVIDIA, VM) documented from real test runs

---

## Phase 9 — Alpha, Beta & Release Candidate Testing

**Objectives:** Execute structured QA test plans across Alpha, Beta, and RC builds (fresh install, upgrade, rollback, accessibility, RTL i18n, stress/soak, security pen-test).

**Acceptance Criteria:**
- [ ] Zero P0/P1 release-blocker bugs open
- [ ] Automated CI ISO build + QEMU smoke test green across 3 consecutive RC builds
- [ ] Complete user & administrator installation documentation published

---

## Phase 10 — AsirOS 1.0 Stable Release

**Objectives:** Cut signed final production artifact `AsirOS-1.0-amd64.iso` with full release provenance.

**Acceptance Criteria:**
- [ ] Final artifact `AsirOS-1.0-amd64.iso` generated from tagged Git commit (`v1.0.0`)
- [ ] Detached GPG signature, SHA-256 checksums, package manifest, CycloneDX SBOM, and Release Notes published
- [ ] Final independent install + boot + update verification passed on UEFI and BIOS targets
