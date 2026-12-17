# AsirOS 1.0 — Project Status & Continuity Tracker

**Last Updated:** 2026-12-17  
**Current Phase:** Phases 1–4 & 6 Native App Suite Built; Desktop ISO (`AsirOS-1.0-amd64.iso`) Assembled on Ubuntu 26.04 LTS (`resolute`)  
**Next Milestone:** QEMU Graphical Boot Verification of Latest Desktop ISO (PR #17+), Phase 4 Acceptance (XWayland, PipeWire, HiDPI), UEFI GRUB Default Boot, and Phase 3.5 BIOS/LUKS2  

---

## 1. Host & Build Environment Audit (Observed 2026-12-15)

| Component | Observed State | Engineering Assessment |
|---|---|---|
| Host OS | Windows 11 (`10.0.26200.0`), non-admin shell | Suitable as IDE / Git orchestration host only |
| Host Hardware | 22 logical CPUs, 31.6 GB RAM (~29.4 GiB), ~577 GiB free on `C:` | Exceeds recommended build & VM hardware specs |
| Workspace Path | Inside OneDrive-synced folder (`OneDrive - Super Micro Computer, Inc\...`) | **CRITICAL:** Source code only. Never build Linux rootfs/ISOs inside OneDrive/NTFS. |
| Hyper-V | `vmms` service is **Running** (`Automatic`), querying VMs needs Admin/Hyper-V Admin | **Recommended** isolated Ubuntu Server LTS build VM path |
| WSL2 | **Not installed** (`wsl --install` has not been run) | Alternative isolated Linux build environment (requires elevated setup) |
| SSH Client | OpenSSH 9.5p2 installed; no AsirOS build host configured in `~/.ssh/config` | Ready to connect once Ubuntu Server VM or remote build server is available |
| Docker / QEMU / VirtualBox | Not installed on Windows host | QEMU/KVM & build toolchain will run inside Ubuntu Server LTS build VM (with Hyper-V nested virtualization) |
| Git / GitHub CLI | Git 2.55.0 (`origin`: `itechamericas/AsirOS---V1.0`), `gh` authenticated (`repo`, `workflow`) | Ready for version control and GitHub Actions CI |
| Python / Node.js | Python 3.11.9, Node.js v24.24.0 | Used for cross-platform repo verification and unit tests |
| Agent Guidelines File | Present as `AGNENTS.md` (filename typo for `AGENTS.md`) | Preserved unmodified; read in full |

---

## 2. Phase 1 Deliverables Status

| # | Deliverable | Location | Status |
|---|---|---|---|
| 1 | Ubuntu LTS baseline evaluation (24.04 vs 26.04) | `docs/adr/0001-ubuntu-lts-baseline.md` | Complete |
| 2 | Dev machine & target hardware requirements | `docs/HARDWARE_REQUIREMENTS.md` | Complete |
| 3 | Complete system architecture | `ARCHITECTURE.md` | Complete |
| 4 | Technology stack & architectural justification | `docs/adr/0001`–`0004` | Complete |
| 5 | Git repository structure & hygiene | `.gitignore`, `.gitattributes`, full tree | Complete |
| 6 | Automated dev environment setup scripts | `scripts/setup-dev-env.sh`, `infrastructure/windows/provision-windows-host.ps1` | Complete (Linux execution pending VM) |
| 7 | Automated minimal rootfs build script | `scripts/build-rootfs.sh` | Complete & Hardened (Linux execution pending VM) |
| 8 | Ubuntu & Debian package compatibility strategy | `docs/PACKAGE_COMPATIBILITY.md`, `repositories/apt/` | Complete |
| 9 | Initial AsirOS branding & Design System | `branding/`, `desktop/design-system/`, `themes/`, `wallpapers/`, `docs/DESIGN_SYSTEM.md` | Complete (WCAG 2.1 AA verified) |
| 10 | Bootable ISO generation strategy & script | `docs/ISO_BUILD_STRATEGY.md`, `scripts/build-iso.sh` | Complete & Hardened (Linux execution pending VM) |
| 11 | QEMU/KVM testing guide & automation | `docs/QEMU_TESTING.md`, `scripts/test-qemu.sh`, `tests/smoke/` | Complete (Linux execution pending VM) |
| 12 | Security architecture & STRIDE threat model | `SECURITY.md`, `security/SECURITY_ARCHITECTURE.md`, `security/THREAT_MODEL.md`, configs | Complete & Audited |
| 13 | Detailed development roadmap | `ROADMAP.md` | Complete |
| 14 | First working engineering milestone & native packages | `packages/asir-base`, `packages/asir-branding`, `desktop/shell`, `applications/asir-welcome`, `tests/unit` | Phase 1 verified; Phase 2 ISO build pending Ubuntu VM |

---

## 3. Active Blockers & Risks

1. **No Running Linux Build Environment Yet (Blocker for Phase 2 Execution):**
   - WSL2 is not installed and Hyper-V VM management requires Administrator privileges (or an SSH-reachable Ubuntu Server LTS host).
   - **Resolution Paths (choose one):**
     1. *(Recommended)* Create an isolated **Hyper-V Ubuntu Server 24.04 LTS VM** with nested virtualization enabled (commands via `.\infrastructure\windows\provision-windows-host.ps1 -Mode HyperV-Plan` in elevated PowerShell).
     2. Enable **WSL2** (`wsl --install -d Ubuntu-24.04`) from elevated PowerShell and build on native WSL2 ext4 (`/var/lib/asiros-build`).
     3. Provide SSH access to an existing **Ubuntu Server LTS** build machine.
     4. Trigger the included **GitHub Actions** workflow (`.github/workflows/ci.yml` -> `build_iso: true`) on an isolated Ubuntu 24.04 runner.
2. **Qt 6 / KWin 6 Version Gap on Ubuntu 24.04 LTS:**
   - Ubuntu 24.04 (`noble`) ships Qt 6.4.2 and KWin 5 (Qt 5). Tracked in ADR-0001 with an enforced script guard (`build-rootfs.sh` requires `resolute` for `ASIROS_PROFILE=desktop`) prior to Phase 4 ADE build.
3. **UEFI Secure Boot Media Signing (Phase 3/8):**
   - Phase 1–2 alpha ISOs use standalone unsigned GRUB EFI (Secure Boot disabled in test VM); Phase 3/8 upgrades EFI staging to Canonical's `shim-signed` + `grub-efi-amd64-signed` chain.

---

## 4. Verification & Audit Log

- **2026-12-15:** Independent **Architecture/Build/UI-UX Review** and **Security Architecture Audit** completed via specialized subagents. All critical and high findings resolved:
  - Fixed GRUB standalone `(memdisk)` module prefix & BIOS hybrid modules + per-build ISO marker file (anti-label-spoofing).
  - Fixed `asir-base` Debian `dpkg-divert` conffile safety (diverts `/usr/lib/os-release` only).
  - Added Ubuntu NetworkManager Ethernet override (`10-globally-managed-devices.conf`) and restored `systemd-resolved` stub symlink (`/etc/resolv.conf`).
  - Hardened `build-rootfs.sh` & `build-iso.sh` against command/sed injection, unsafe paths (`realpath -m`), leaked mounts (`findmnt -R` + `--one-file-system`), and unverified `.deb` installs (`SHA256SUMS` + allowlist).
  - Hardened `nftables.conf` (table-scoped cleanup preserving Docker/Podman, DHCPv4/v6, RFC 4890 IPv6 NDP/MLD, mDNS, loopback source anti-spoofing), `modprobe` (`install ... /bin/false`), `sysctl` (`rp_filter = 2`), PAM `pwquality` (`enforce_for_root` + `cracklib-runtime`), AppArmor/systemd firstboot ordering, strict APT pinning (`Pin-Priority: -1`), and gated serial autologin on `asiros.serial_autologin=1`.
  - Fixed Qt 6 / QML `LayoutMirroring` on `ColumnLayout`, `AsirDesign` packaging/import paths, `fa_AF` fallback, WCAG 2.1 AA contrast across all 6 accents + muted text + offset keyboard focus rings.
- **2026-12-15:** `python scripts/verify-repo.py` and `python -m unittest discover -s tests/unit -v` passed 100% with strict LF line endings verified across all Linux artifacts.
- **2026-12-16:** **Phase 2 Milestone 1 (bootable CLI ISO) verified** on the Ubuntu 26.04.1 LTS build VM (`asiros-v1-0`, KVM available):
  - `scripts/build-packages.sh`: `asir-base` and `asir-branding` built; `lintian --fail-on error` passes (fixes `099eae4`, `b80579b`).
  - `scripts/build-rootfs.sh` (noble): completes with the `asir` live user created. Root cause of the earlier missing user: the `netdev` group was absent, and `unmount_chroot` left `set -e` disabled for the rest of the build (fixed in `e07d724`).
  - `scripts/build-iso.sh`: `AsirOS-1.0-amd64.iso` (1.2 GB) with UEFI and Legacy BIOS El Torito records after the BIOS bootloader fix (`720832a`); SHA-256 verified.
  - `tests/smoke/qemu-boot-test.py --boot direct` (kernel/initrd extracted from the ISO, 2 GiB guest): **PASS**. Verified `NAME="AsirOS"`, `VERSION_ID="1.0"`, `dpkg`/`apt` versions, and the `asiros_filter` nftables table from the live shell.
  - Firmware boot through the GRUB Serial Console entry (`--boot firmware`): **UEFI PASS** and **BIOS PASS** (run logs from the build VM, commit `d4e40ff`).
- **2026-12-16 (re-verified on `origin/main` `8dee47f`, after PR #1 merged the Phase 3 hardening):** ISO rebuilt on the build VM. `build-packages.sh`, `build-rootfs.sh`, and `build-iso.sh` exit 0. `AsirOS-1.0-amd64.iso` SHA-256 `43ee9e6c3dd44aa7a665610630232c5dd8ca944de836ba8cc7164a129dfa3ff5`.
  - `tests/smoke/qemu-runtime-checks.py` (direct boot, 2 GiB guest): **17/17 PASS**. Covers os-release, `dpkg` audit, `asir-base`/`asir-branding` installed, systemd units, nftables default-deny inbound, AppArmor enforcing (8 profiles) with the firstboot profile loaded, sysctl hardening, `apt update` with networking, and the unattended-upgrades Ubuntu origin.
  - Firmware boot on this ISO: UEFI **PASS** and BIOS **PASS** (`qemu-boot-test.py --boot firmware`).
  - Boot to shell: 3.9 s (`systemd-analyze`, firmware/GRUB excluded). Idle RAM on this ISO was **271 MiB used**, above the 250 MiB target. The largest new consumer is `unattended-upgrades.service` (~21 MB RSS, a shutdown-hook daemon from Phase 3). It is now masked in the live rootfs only (`scripts/build-rootfs.sh`); the package and APT policy remain for installed systems.
  - After the mask, on the rebuilt ISO: idle RAM **238 MiB used** (meets the target); `qemu-runtime-checks.py` **17/17 PASS**; UEFI and BIOS firmware boot **PASS**.
  - `apt update` in the live guest exceeded the 120 s check limit (about 6 MB of Translation indexes over user-mode networking) and passed at 300 s. The check's timeout is now 300 s.
- **2026-12-16 (Phase 3 verification, `origin/main` `b05f5c9`):** `scripts/build-repo.sh --dev-key` publishes `asir-base` and `asir-branding` into a `reprepro` repo (codename `dawn`) with a signed `InRelease`. Verified with a temporary apt config on the build VM, without changing the system's APT: `apt-get update --error-on=any` **accepts** the exported AsirOS key and **rejects** an untrusted keyring with `NO_PUBKEY`. Result: **PASS**.
  - This used the INSECURE dev key. The production signing key is still an offline/HSM release step (`ASIROS_REPO_SIGNING_KEY`).
  - Phase 3 items verified on the rebuilt ISO: nftables default-deny, AppArmor enforcing (`apparmor-enforcing(8)`), `sysctl` hardening, and the Ubuntu security origin for unattended upgrades (config check; the live service is masked for RAM).
- **2026-12-16 (ADR-0001 gate, `resolute` = Ubuntu 26.04 LTS):** `ASIROS_UBUNTU_SUITE=resolute` builds `asir-base`/`asir-branding` (lintian clean), the rootfs, and the ISO, all exit 0. Runtime checks **17/17 PASS**, UEFI and BIOS firmware boot **PASS**, idle RAM **236 MiB used** (target 250 MiB). `resolute` is now the default baseline (`base/config/asir-release.env`).
  - **Still open for Phase 4:** verify Qt 6.8+ and KWin 6 install and run in this image. Until that passes, the ADE build stays blocked.
  - Constraints observed: the 5.3 GiB build VM froze when a rootfs build ran alongside a 3 GiB QEMU guest, and when two QEMU guests ran at once. Run one QEMU guest at a time. The default GRUB entry writes only to the VGA console (`quiet splash`), so serial checks must use the Serial Console entry.
