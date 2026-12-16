# Contributing to AsirOS 1.0

Thank you for contributing to AsirOS. All contributors must follow strict operating system engineering, security, and reproducibility standards.

## Core Engineering Rules

1. **Isolated Builds Only**: Never modify your Windows or Linux host into AsirOS. Always construct rootfs images in isolated directories (`/var/lib/asiros-build`) inside a dedicated Ubuntu build VM or container.
2. **No Hardcoded Secrets**: Never commit passwords, private GPG keys, SSH keys, API tokens, or signing certificates.
3. **Line Endings**: All Linux scripts, systemd units, Makefiles, and Debian packaging files must use **LF** line endings (enforced via `.gitattributes`).
4. **Conventional Commits**: Use `feat:`, `fix:`, `chore:`, `docs:`, `refactor:`, `security:`, `test:`, `build:`.
5. **Architecture Decision Records**: Major technical changes (kernel, compositor, package policy, security controls, installer) require an ADR in `docs/adr/`.
6. **Verify Before Merging**:
   - Run `python scripts/verify-repo.py`
   - Run `python -m unittest discover -s tests/unit -v`
   - On Linux: run `shellcheck scripts/*.sh`
   - For OS image changes: verify clean boot in QEMU/KVM (`./scripts/test-qemu.sh`)

## Directory Ownership

| Directory | Purpose |
|---|---|
| `base/` | Release definitions, APT configs, package manifests |
| `packages/` | Native `.deb` source packages |
| `scripts/` | Build, packaging, ISO, and test automation |
| `security/` | Firewall, AppArmor, sysctl, threat model, SBOM |
| `desktop/` | Asir Desktop Environment (Qt 6 / QML / Wayland) |
| `applications/` | Native AsirOS Qt 6 / QML applications |
| `docs/` | ADRs and technical specifications |

## Security Disclosures

Do not open public issues for security vulnerabilities. Follow [`SECURITY.md`](SECURITY.md).
