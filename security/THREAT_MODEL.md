# AsirOS 1.0 — STRIDE Threat Model

**Scope:** Build pipeline, live ISO media (`AsirOS-1.0-amd64.iso`), installed desktop OS, native packages (`asir-*`), and APT repository supply chain.  
**Last Reviewed:** 2026-12-15 (Phase 1)

---

## 1. System Assets & Trust Boundaries

| Trust Boundary | Untrusted Inputs | Protected Assets |
|---|---|---|
| **TB-1: Build Host <-> ISO Pipeline** | Upstream mirrors, third-party Git PRs, build scripts | Build host OS, signing keys, output ISO integrity |
| **TB-2: Network <-> AsirOS Endpoint** | Public Wi-Fi, LAN peers, malicious DNS, inbound probes | Local services, user traffic, credentials |
| **TB-3: Third-Party Apps <-> Core OS** | Downloaded `.deb`, Debian packages, Flatpaks, AppImages | Rootfs integrity, user `$HOME`, secret keyring |
| **TB-4: Physical Access <-> Hardware** | Stolen laptop, evil-maid USB boot, DMA peripherals | Encrypted disk data, boot chain, locked session |

---

## 2. STRIDE Analysis & Concrete Mitigations

| Category | Threat Scenario | Severity | Implemented / Planned Mitigation | Status |
|---|---|---|---|---|
| **Spoofing** | Rogue APT mirror or MITM serves trojanized `.deb` | Critical | DEB822 `Signed-By` keyring binding (`ubuntu-archive-keyring.gpg` + AsirOS GPG key); never use `[trusted=yes]` | Implemented (`base/apt/`) |
| **Spoofing** | Evil-maid modifies kernel/initrd on unencrypted `/boot` | High | UEFI Secure Boot chain (`shim-signed` + signed kernel) + TPM 2.0 PCR sealing (Phase 7–8) | Architecture + Phase 7–8 |
| **Tampering** | Build script accidentally mutates host `/` or leaks chroot mounts | Critical | Hard guardrails in `build-rootfs.sh` rejecting `/`, NTFS/OneDrive paths, and `trap` cleanup unmount handler | Implemented (`scripts/build-rootfs.sh`) |
| **Tampering** | Third-party Debian repo silently overwrites `libc6`/`openssl` | High | Debian repos strictly prohibited; `99-asiros-pin.pref` pins only `asir-*`; 3-tier compat policy | Implemented (`repositories/apt/`) |
| **Tampering** | Unprivileged process modifies system files or injects via `ptrace` | High | `kernel.yama.ptrace_scope=1`, `fs.protected_*`, AppArmor enforcing profiles, Polkit auth | Implemented (`security/`) |
| **Repudiation** | Undetected unauthorized privilege escalation or package tampering | Medium | `systemd-journald`, `auditd` (Phase 3), dpkg audit logs, reproducible buildinfo + SBOM | Phase 1–3 |
| **Information Disclosure** | Unattended laptop stolen while powered off | High | LUKS2 full-disk encryption (Argon2id + AES-XTS-512) first-class in Asir Installer | Planned Phase 7 |
| **Information Disclosure** | Wi-Fi tracking & plaintext DNS snooping on public networks | Medium | NetworkManager MAC randomization + IPv6 privacy + `systemd-resolved` DNS-over-TLS + LLMNR off | Implemented (`networking/`) |
| **Information Disclosure** | X11 app silently keylogs password in another window | High | Wayland-first session (KWin Wayland) + `xdg-desktop-portal` explicit permissions | Architecture + Phase 4 |
| **Information Disclosure** | Live ISO exposes SSH with default password on local network | Critical | Zero hardcoded passwords; root locked; SSH disabled by default in `90-asiros.preset`; default-deny `nftables` | Implemented (`services/`, `security/`) |
| **Denial of Service** | Inbound network scan / SYN flood / local fork exhaustion | Medium | `nftables` default-deny inbound + `tcp_syncookies=1` + `rp_filter=1` + systemd resource limits | Implemented (`security/`) |
| **Elevation of Privilege** | Vulnerable desktop helper or SUID binary exploited to root | High | `fs.suid_dumpable=0`, `unprivileged_bpf_disabled=1`, `NoNewPrivileges=yes` in systemd units, AppArmor profiles | Implemented (`security/`, `services/`) |

---

## 3. Security Review Gate

Any PR modifying `scripts/build-*.sh`, `packages/asir-base`, `security/`, `installer/`, or `repositories/` MUST be reviewed against this threat model before merging.
