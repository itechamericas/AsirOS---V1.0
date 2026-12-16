# ADR-0003: Ubuntu & Debian Package Compatibility Strategy

- **Status:** Accepted
- **Date:** 2026-12-15
- **Roles:** Senior Ubuntu & Debian Engineer, Senior Security Architect

---

## Context

AsirOS 1.0 must preserve full native `apt` and `dpkg` compatibility with Ubuntu LTS repositories while supporting Debian packages safely, Flatpak, AppImage, optional Snap, and developer toolchains — without breaking system ABI integrity or creating a "FrankenDebian/FrankenUbuntu" dependency mess.

---

## Decision

1. **Primary Package System:** Retain upstream **APT** and **DPKG** unmodified. Do NOT write a replacement low-level package manager.
2. **Repository Hierarchy & APT Pinning:**
   - Official Ubuntu LTS pockets (`main`, `restricted`, `universe`, `multiverse`, `-updates`, `-security`) at standard `Priority: 500`.
   - AsirOS signed APT repository (`deb.asiros.org` / local signed `reprepro`) pinned at `Priority: 600` **strictly scoped to `asir-*` packages** and explicitly reviewed branding/desktop packages — never shadowing core Ubuntu `libc6`, `openssl`, `systemd`, or `linux-*` security packages unless audited and documented.
3. **Strict Prohibition on Mixing Debian & Ubuntu Repositories:**
   - Never add Debian `sources.list` entries directly onto AsirOS.
   - Debian `.deb` packages are supported through three safe tiers (detailed in `docs/PACKAGE_COMPATIBILITY.md`):
     - **Tier 1 (Direct Compatible):** Pure architecture-independent (`all`) or ABI-compatible `.deb` packages verified via `apt install ./pkg.deb` dependency dry-run.
     - **Tier 2 (Source Rebuild):** Rebuild Debian source packages (`dpkg-buildpackage` / `sbuild`) cleanly against AsirOS's Ubuntu LTS toolchain and publish into the AsirOS signed repository.
     - **Tier 3 (Isolated Container):** Run Debian-specific apps requiring Debian-only glibc/library versions inside `distrobox` / Podman Debian containers with transparent desktop export.
4. **Universal Formats:** Pre-configure **Flatpak** (Flathub optional opt-in during `Asir Welcome`), enable **AppImage** support (`libfuse2t64` where needed), and keep **Snap** optional (not forced).
5. **Graphical Store:** Build **Asir Store** (Phase 6) as a clean Qt 6/QML UI over PackageKit/APT + libflatpak + AppImage metadata.

---

## Consequences
- Preserves 100% Ubuntu LTS security update compatibility and zero broken `dpkg` states.
- Gives users safe access to Debian-only tools without destabilizing core system libraries.
