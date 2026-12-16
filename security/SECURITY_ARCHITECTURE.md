# AsirOS 1.0 — Enterprise Security Architecture

AsirOS 1.0 is engineered with **Security by Design** and **Privacy by Default**. Security controls are layered across boot, kernel, storage, network, mandatory access control, application sandboxing, credential management, and software supply chain.

---

## 1. Defense-in-Depth Control Layers

### Layer 1: Firmware, Boot & Platform Integrity
- **UEFI Secure Boot:** Uses Canonical's signed `shim-signed` -> `grub-efi-amd64-signed` -> Ubuntu LTS signed kernel chain (`linux-image-generic`). Custom kernel modules are avoided unless signed via MOK/enterprise keys.
- **TPM 2.0:** `tpm2-tools` and `systemd-cryptenroll` support planned for hardware-backed LUKS2 key sealing and measured boot attestation (Phase 7–8).
- **Bootloader Hardening:** Kernel boot parameters enforce `apparmor=1 security=apparmor` on every boot entry.

### Layer 2: Kernel & Memory Protection (`security/sysctl/99-asiros-hardening.conf`, `kernel/modprobe/asiros-blacklist.conf`)
- `kernel.kptr_restrict = 2` (hide kernel pointers from unprivileged users)
- `kernel.dmesg_restrict = 1` (restrict kernel ring buffer access)
- `kernel.yama.ptrace_scope = 1` (restrict `ptrace` to parent processes)
- `kernel.unprivileged_bpf_disabled = 1` and `net.core.bpf_jit_harden = 2`
- `fs.protected_hardlinks = 1`, `fs.protected_symlinks = 1`, `fs.protected_fifos = 2`, `fs.protected_regular = 2`
- `fs.suid_dumpable = 0` (prevent core dumps from setuid binaries)
- Strict reverse-path filtering (`rp_filter = 1`), ICMP redirect rejection, SYN cookies (`tcp_syncookies = 1`), and legacy kernel network protocol blacklisting (`dccp`, `sctp`, `rds`, `tipc`, etc.).

### Layer 3: Storage Encryption & Credentials
- **Full-Disk Encryption:** LUKS2 (`aes-xts-plain64`, 512-bit key, Argon2id PBKDF) configured as a first-class option in `Asir Installer` (Calamares).
- **Password Quality:** Enforced via `libpam-pwquality` (`security/pam/asiros-pwquality.conf`) requiring minimum length 12, dictionary checks, and character complexity for installed user accounts.
- **Zero Hardcoded Secrets:** Locked root password, no default SSH credentials, SSH disabled by default (`services/presets/90-asiros.preset`).
- **Secret Storage:** Standard `org.freedesktop.secrets` D-Bus keyring unlocked via PAM.

### Layer 4: Mandatory Access Control & Sandboxing
- **AppArmor:** Enforcing mode by default for system daemons and AsirOS components (`security/apparmor/`).
- **Wayland Security Isolation:** Native Wayland eliminates X11 global keylogging and cross-window screen scraping; screen capture and file picking require explicit user consent via `xdg-desktop-portal`.
- **Flatpak / OCI Sandboxing:** Third-party GUI apps installed via Flatpak run inside `bubblewrap` namespaces with portal-mediated permissions; Docker/Podman containers run unprivileged (rootless Podman supported natively).

### Layer 5: Network & Firewall (`security/nftables/nftables.conf`, `networking/`)
- **Default-Deny Inbound Firewall:** `nftables` enabled at boot (`input policy drop`, allowing loopback, `established/related`, safe ICMPv4/ICMPv6 neighbor discovery, and explicitly opened services only).
- **Privacy Defaults:** NetworkManager randomizes Wi-Fi MAC addresses during scanning (`wifi.scan-rand-mac-address=yes`), enables IPv6 privacy extensions (`RFC 4941`), and `systemd-resolved` prefers opportunistic DNS-over-TLS with LLMNR disabled.

### Layer 6: Software Supply Chain, SBOM & Vulnerability Management
- **Signed Repositories:** All official Ubuntu LTS repos verified by `ubuntu-archive-keyring`; AsirOS native repository signed via offline/HSM GPG keys (`repositories/conf/distributions`).
- **Software Bill of Materials (SBOM):** Every ISO build generates a CycloneDX JSON SBOM (`AsirOS-1.0-amd64.sbom.cdx.json`) + `dpkg-query` manifest + SHA-256 checksums.
- **Automated Auditing:** CI executes static security linting, `shellcheck`, secret scanning, and CVE scanning (`trivy` / `grype`) on built rootfs/SBOMs.
- **Unattended Security Updates:** Ubuntu LTS `-security` pocket updates remain unblocked by APT pinning (`repositories/apt/99-asiros-pin.pref`).

### Layer 7: Logging, Integrity & Recovery
- Persistent `systemd-journald` structured logging, `auditd` security auditing (Phase 3+), Btrfs snapshot rollback support (Phase 7+), and recovery boot mode.
