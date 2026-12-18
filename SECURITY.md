# AsirOS 1.0 & AsirOS ADE — Security Policy

## Supported Versions

| Product / Version | Status | Security Support |
|---|---|---|
| `AsirOS 1.0` (Standalone ISO) | Active Development | Tracked against Ubuntu 26.04 LTS security pockets |
| `AsirOS ADE 1.0` (Standalone Desktop Environment) | Active Development | Native APT security updates on host Ubuntu/Debian |

## Security Principles

AsirOS 1.0 and AsirOS ADE are engineered with **Security by Design**, **Least Privilege**, and **Privacy by Default**:

1. **Zero Hardcoded Secrets**: No default root passwords, static SSH keys, embedded GPG private keys, or hardcoded release signing credentials anywhere in the repository or built artifacts.
2. **Cryptographic Supply-Chain Verification**:
   - All remote downloads use HTTPS with TLS 1.2+ (`curl --proto '=https' --tlsv1.2`).
   - Release bundles, ISO images, and package directories ship `SHA256SUMS` and detached GPG signatures (`SHA256SUMS.asc`).
   - APT repositories are signed with `reprepro` (`InRelease` + `Release.gpg`) and bound to a dedicated keyring under `/usr/share/keyrings/asiros-ade-archive-keyring.gpg` via DEB822 `Signed-By:`.
   - Signature verification is **never** disabled (`[trusted=yes]` and `--allow-unauthenticated` are forbidden and rejected by `scripts/verify-repo.py`).
   - Independent trust path: release signing key fingerprints must be verified independently (`ASIROS_SIGNING_KEY_FINGERPRINT` / `gpg --show-keys --with-fingerprint`) rather than trusting an unverified checksum fetched from the same origin.
3. **Least-Privilege Desktop & System Bridge**:
   - The ADE shell, compositor, file manager, and applications never run as `root`.
   - Privileged actions use Polkit (`pkexec`) and `systemd-logind` authorization.
   - `/usr/libexec/asiros-system` and `/usr/libexec/asiros-launch` enforce strict regex allow-lists and execute commands directly via `argv` lists (`shell=False`).
4. **Host System & User Data Protection (Standalone ADE)**:
   - `install.sh`, `update.sh`, and `uninstall.sh` never modify `/etc/os-release`, user passwords, SSH configuration, firewall policies, or personal files in `/home/*`.
   - Predefined user accounts and automatic login are never created on installed systems.
5. **Defense in Depth (Standalone AsirOS ISO)**:
   - AppArmor mandatory access control, default-deny inbound `nftables` / UFW workstation firewall, kernel `sysctl` hardening, LUKS2 full-disk encryption, CycloneDX 1.5 SBOMs, and vulnerability scanning (`scripts/scan-iso-security.sh`).
6. **Privacy by Default**:
   - Zero hidden telemetry. ADE never transmits user files, usernames, passwords, SSH keys, browser profiles, or system configurations to GitHub or external services.
   - ADE operates fully offline after installation except for features that inherently require network access.

## Detailed Security Documentation

- [`security/SECURITY_ARCHITECTURE.md`](security/SECURITY_ARCHITECTURE.md) — Defense-in-depth technical controls
- [`security/THREAT_MODEL.md`](security/THREAT_MODEL.md) — STRIDE threat model and mitigations
- [`security/nftables/nftables.conf`](security/nftables/nftables.conf) — Default workstation firewall policy
- [`security/sysctl/99-asiros-hardening.conf`](security/sysctl/99-asiros-hardening.conf) — Kernel & network hardening parameters
- [`security/apparmor/`](security/apparmor/) — Mandatory Access Control profiles

## Reporting a Vulnerability

**Do not report security vulnerabilities through public GitHub Issues.**

Please report suspected vulnerabilities privately via **GitHub Security Advisories** on the repository (`Security -> Advisories -> Report a vulnerability`).

Include:
- Affected component, package name, or script path
- Steps to reproduce or proof of concept
- Assessed impact and suggested mitigation (if known)

Target response timeline:
- Acknowledgment within **48 hours**
- Triage and severity assessment (CVSS v3.1) within **5 business days**
- Coordinated disclosure after a fix is verified and released
