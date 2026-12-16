# AsirOS 1.0 — Security Policy

## Supported Versions

| Version | Status | Security Support |
|---|---|---|
| `1.0` (In Development — Phase 1) | Active Development | Tracked against Ubuntu LTS security pockets |

## Security Principles

AsirOS 1.0 is engineered with **Security by Design** and **Privacy by Default**:

1. **Zero Hardcoded Secrets**: No default root passwords, static SSH keys, embedded GPG private keys, or hardcoded credentials anywhere in the repository or built ISOs.
2. **Upstream Ubuntu Security Compatibility**: All base packages track official Ubuntu LTS `-security` repositories without holding back critical CVE patches.
3. **Defense in Depth**: AppArmor mandatory access control, default-deny inbound `nftables` firewall, kernel `sysctl` hardening, LUKS2 full-disk encryption, and Secure Boot / TPM 2.0 readiness.
4. **Supply-Chain Transparency**: Every build generates a CycloneDX SBOM, complete package manifest, and SHA-256 checksums; all native repositories and releases are GPG-signed.
5. **Privacy by Default**: Zero hidden telemetry. Any future crash reporting or diagnostics must be explicitly opt-in and transparent.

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
