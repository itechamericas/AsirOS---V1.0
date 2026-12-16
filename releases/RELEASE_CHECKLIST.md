# AsirOS 1.0 — Release Verification Checklist

Target Final Deliverable: `AsirOS-1.0-amd64.iso`

## Pre-Release Gates
- [ ] All CI verification, unit tests, and ShellCheck jobs pass on tagged commit
- [ ] Native packages (`asir-base`, `asir-branding`, ADE packages) pass `lintian` with 0 errors
- [ ] `AsirOS-1.0-amd64.iso` built cleanly in an isolated Ubuntu LTS environment
- [ ] SHA-256 checksum generated (`AsirOS-1.0-amd64.iso.sha256`) and detached GPG signature verified
- [ ] CycloneDX SBOM (`AsirOS-1.0-amd64.sbom.cdx.json`) generated and vulnerability scan shows 0 Critical / 0 unmitigated High CVEs
- [ ] QEMU UEFI (`OVMF`) and Legacy BIOS (`SeaBIOS`) boot smoke tests pass
- [ ] Bare-VM installation (UEFI + LUKS2 and standard GPT) + reboot + `apt update` verified
- [ ] Light/Dark theme, English LTR + Persian/Dari & Arabic RTL layouts, and accessibility checks verified (Phase 5+)
- [ ] Performance benchmarks recorded and compared against `ARCHITECTURE.md` targets
