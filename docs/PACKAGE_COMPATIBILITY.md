# AsirOS 1.0 — Ubuntu & Debian Package Compatibility Strategy

## 1. Core Policy

AsirOS 1.0 preserves the native **APT** and **DPKG** toolchain and maintains binary compatibility with its chosen Ubuntu LTS foundation (`noble` for Phase 2 CLI bootstrap; `resolute` evaluation gate before Phase 4 ADE — see [ADR-0001](adr/0001-ubuntu-lts-baseline.md)).

### Non-Negotiable Rules
1. **Never mix Debian APT repositories directly into `/etc/apt/sources.list.d/`.** Debian and Ubuntu differ in `glibc`, `openssl`, `t64` transition suffixes, Python minor versions, and library SONAMEs. Mixing repos breaks `apt upgrade` and causes unrecoverable dependency conflicts.
2. **Never pin AsirOS repositories globally over Ubuntu security updates.** AsirOS repository pinning (`repositories/apt/99-asiros-pin.pref`) scopes elevated priority (`600`) strictly to `asir-*` packages so Ubuntu `-security` patches always apply automatically.
3. **Evaluate every third-party package before inclusion.**

---

## 2. Supported Software Ecosystem Matrix

| Ecosystem | Support Level | Implementation |
|---|---|---|
| APT & DPKG | **Native (Primary)** | Standard Ubuntu LTS `apt` + `dpkg` |
| Official Ubuntu LTS Repos | **Native** | `main`, `restricted`, `universe`, `multiverse`, `-updates`, `-security` |
| AsirOS Signed Repo | **Native** | `reprepro` GPG-signed repo (`asir-*` packages, ADE, native apps) |
| Ubuntu-Compatible `.deb` | **Native** | `apt install ./package.deb` or Asir Store GUI |
| Flatpak | **First-Class (Phase 3+)** | Pre-installed `flatpak` + `xdg-desktop-portal`, Flathub opt-in |
| AppImage | **Supported** | Native execution support + Asir Store desktop integration |
| Snap | **Optional** | Not forced by default; user-installable via `apt install snapd` |
| Docker & Podman | **First-Class** | `podman` native + official Docker CE repository support |
| Developer Toolchains | **Native** | GCC, Clang/LLVM, Python 3, Rust/Cargo, Node.js, OpenJDK, .NET SDK |
| GNOME & KDE Apps | **Native** | Supported via Wayland/XWayland + `xdg-desktop-portal` + unified theming |

---

## 3. Three-Tier Debian Package Compatibility Workflow

When a user or engineer needs software distributed only for Debian:

### Tier 1 — Direct Compatibility Audit (Zero-Risk Check)
Before installing a standalone Debian `.deb`, validate dependencies without mutating the system:
```bash
dpkg-deb -I candidate.deb
apt-get --simulate install ./candidate.deb
```
Accept only if all dependencies resolve cleanly against official Ubuntu LTS repositories with zero package removals or downgrades of core libraries (`libc6`, `libstdc++6`, `libssl3*`, `systemd`).

### Tier 2 — Clean Source Rebuild (Recommended for AsirOS Repo Inclusion)
If a Debian binary `.deb` has an ABI/SONAME mismatch:
1. Fetch the Debian `.dsc` source package.
2. Rebuild inside a clean AsirOS `sbuild` / `pbuilder` chroot targeting our Ubuntu LTS suite (`dpkg-buildpackage -us -uc`).
3. Run `lintian`, verify runtime behavior, sign, and publish to the AsirOS APT repository (`reprepro`).

### Tier 3 — Isolated Debian Container (`distrobox` / Podman)
For legacy or Debian-exclusive software stacks that cannot be cleanly rebuilt:
```bash
distrobox create --name debian-compat --image debian:stable
distrobox enter debian-compat
# Export GUI apps cleanly to ADE launcher:
distrobox-export --app <app-name>
```
This gives seamless desktop integration with zero risk to the host AsirOS root filesystem.
