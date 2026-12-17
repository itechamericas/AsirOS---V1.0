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
- [x] Isolated Ubuntu Server LTS build environment provisioned (WSL2 or Hyper-V VM) and `setup-dev-env.sh` verified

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
- [x] `nft list ruleset` confirms default-deny inbound firewall active at boot
- [x] `aa-status` confirms AppArmor active in enforcing mode with zero broken core services
- [x] `reprepro` hosts signed AsirOS APT repo and `apt update` verifies GPG signature cleanly
- [x] `sysctl` hardening parameters verified active at runtime
- [x] Unattended security updates configured against Ubuntu LTS security pockets

---

## Phase 3.5 — Graphical Installer MVP (Install to Disk from the ISO)

**Objectives:** Make AsirOS installable the same way as other Linux distributions. The user boots the ISO and a graphical installer opens. They choose language, keyboard, timezone and target disk, and create their own account: full name, username, password and computer name. The installer then writes a bootable AsirOS system to disk. This brings the core of the Phase 7 installer forward, so AsirOS can be installed and tested on real VMs and PCs before the desktop exists.

**Scope boundary:** The installer runs in a minimal graphical kiosk session on the live ISO and does not depend on ADE (Phase 4). Until Phase 4 lands, the installed system boots to a text login for the account created in the installer. Phase 7 still owns the polished Asir Installer, recovery mode and snapshot rollback.

**Deliverables:**
- ADR-0005, which records two choices:
  - Calamares build: the Ubuntu archive build on the current baseline, or a Qt 6 build.
  - Installer session: a Wayland kiosk compositor such as `cage`, or a minimal X session.
- Installer package list: Calamares, a minimal graphical stack (Mesa, the kiosk compositor and fonts), disk tools (`parted`, `dosfstools`, `e2fsprogs`, `btrfs-progs`, `cryptsetup`) and target bootloader packages (`grub-efi-amd64`, `grub-pc`).
- An "Install AsirOS 1.0" GRUB entry that boots the live system and starts the installer automatically. "Try AsirOS 1.0 (Dawn)" keeps booting to the live console.
- A complete Calamares flow, built from `installer/calamares/`:
  - **Welcome:** requirements check for RAM, disk space and power.
  - **Location and keyboard:** language, timezone and keyboard layout.
  - **Partitions:** erase disk or manual partitioning; ext4 by default, with Btrfs as an option; an optional LUKS2 encryption checkbox.
  - **User:** full name, username, password (strength checked with `libpam-pwquality`) and computer name. Automatic login is off by default.
  - **Install:** summary, progress slideshow with AsirOS branding, and a finished screen that offers a reboot.
- Live-session cleanup on the installed system:
  - Remove the live user, `/etc/sudoers.d/90-asiros-live`, the tty1 and serial autologin drop-ins, and `live-boot`.
  - Regenerate the machine ID and the initramfs.
- Bootloader installation for UEFI (GPT with an EFI system partition) and BIOS (MBR, or GPT with a BIOS boot partition).
- An automated QEMU test that:
  - runs an unattended install onto a blank virtual disk;
  - removes the ISO and boots from the disk;
  - verifies login with the account created during the install.

**Acceptance Criteria:**
- [ ] "Install AsirOS 1.0" opens the graphical installer in QEMU under UEFI and BIOS, and on at least one physical PC
- [ ] Language, keyboard, timezone, target disk, full name, username, password and computer name can all be set in the GUI, and weak passwords are rejected
- [ ] Erase-disk installs complete in both UEFI/GPT and BIOS/MBR modes
- [ ] An optional LUKS2 install prompts for the passphrase at boot and unlocks
- [ ] The installed system boots from disk with the ISO removed and identifies itself as AsirOS 1.0
- [ ] On the installed system, only the account created in the installer can log in:
  - no live user, no autologin and no passwordless `sudo`;
  - root is locked;
  - the user is in the `sudo` group, and `sudo` asks for the user's password.
- [ ] Phase 3 runtime checks (`tests/smoke/guest-runtime-checks.sh`) pass on the installed system
- [ ] The automated QEMU install-and-boot test passes in CI

**Progress (2026-12-16):** implemented; design in `docs/adr/0005-graphical-installer-mvp.md`. In QEMU/KVM under UEFI, a manual GUI erase-disk install and the automated `make install-test` install both completed, booted from disk without the ISO, and logged in as the account created in the installer. On the manual install, the account checks above held and the Phase 3 runtime checks passed 17/17. Still open: the automated post-login checks, BIOS, LUKS2, a physical PC and CI.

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

**Objectives:** Turn the Phase 3.5 installer into the polished `Asir Installer` (Calamares Qt 6, ADE-styled) with LUKS2 encryption, UEFI/BIOS installation, recovery boot entry, Btrfs snapshot rollback support, and hosted APT repository infrastructure.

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
