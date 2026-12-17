# ADR-0001: Ubuntu LTS Foundation Baseline (24.04 LTS vs. 26.04 LTS)

- **Status:** Accepted; `resolute` is the release baseline as of 2026-12-16. The Qt 6.8 / KWin 6 gate item is still pending (see Decision 4)
- **Date:** 2026-12-15
- **Roles:** Principal Systems Architect, Senior Ubuntu & Debian Engineer, Senior Desktop Environment Engineer

---

## Context

AsirOS 1.0 must be derived from a maintained Ubuntu LTS release with long-term security support, broad hardware compatibility, native APT/DPKG ecosystem compatibility, and a modern **Qt 6 + QML + Wayland** desktop environment (Asir Desktop Environment).

Two LTS candidates are available in late 2026:
1. **Ubuntu 24.04 LTS (`noble` — Noble Numbat)**, released April 2024 (standard support until April 2029, ESM until 2034).
2. **Ubuntu 26.04 LTS (`resolute` — Resolute Raccoon)**, released April 2026 (standard support until April 2031, ESM until 2036).

---

## Evaluation Matrix

| Criterion | Ubuntu 24.04 LTS (`noble`) | Ubuntu 26.04 LTS (`resolute`) |
|---|---|---|
| Standard Security Support | Until April 2029 (~2.3 yrs left) | Until April 2031 (~4.3 yrs left) |
| Kernel & Hardware (HWE) | Linux 6.8 GA / 6.11–6.14 HWE | Linux 6.18+ LTS |
| Qt 6 Version in Upstream Repos | Qt 6.4.2 (aging QML/Wayland APIs) | Qt 6.8+ (modern QtQuick, native Wayland) |
| KWin Compositor in Upstream Repos | **KWin 5 (Qt 5 / Plasma 5)** | **KWin 6 (Qt 6 / Plasma 6 Wayland)** |
| PipeWire & Mesa | PipeWire 1.0 / Mesa 24.x–25.x | PipeWire 1.2+ / Mesa 25.x+ |
| Third-Party `.deb` Ecosystem | Maximum maturity today | Rapidly maturing post-26.04.1 point release |
| `mmdebstrap` / `live-boot` Tooling | Battle-tested on 24.04 build hosts | Supported on 24.04+ with updated `debootstrap` scripts |

---

## Critical Engineering Finding

Building an original **Qt 6 + QML + Wayland** desktop environment on Ubuntu 24.04 LTS (`noble`) creates a major dependency mismatch: `noble` ships **KWin 5 (Qt 5)** and **Qt 6.4.2**, forcing AsirOS either to mix Qt 5 and Qt 6 libraries inside the desktop session or to maintain heavy, fragile custom Qt 6.8 + KWin 6 backports.

Conversely, **Ubuntu 26.04 LTS (`resolute`)** ships native **Qt 6.8+**, **KWin 6 Wayland**, modern fractional scaling/HDR Wayland protocols, and two additional years of standard security support through 2031 — critical for a 1.0 OS launching in 2026–2027.

---

## Decision

1. **Parameterize the Ubuntu suite** in `base/config/asir-release.env` via `ASIROS_UBUNTU_SUITE`.
2. **Phase 1–3 Bootstrap Default (`noble` / 24.04 LTS):** Use Ubuntu 24.04 LTS (`noble`) for initial Phase 2 CLI ISO bootstrapping so builds succeed reliably on standard Ubuntu 24.04 Server LTS build hosts and CI runners without custom debootstrap scripts.
3. **Phase 4+ Production Target Gate (`resolute` / 26.04 LTS):** Before implementing Phase 4 (ADE Graphical Stack), run the automated suite-promotion gate verifying `mmdebstrap` + `live-boot` + KWin 6 + Qt 6.8+ against `resolute` (26.04 LTS). Once green in QEMU/KVM, promote `ASIROS_UBUNTU_SUITE=resolute` as the AsirOS 1.0 final release baseline.
4. **Gate result (2026-12-16) — base verified on `resolute`; Qt 6.8 / KWin 6 check still pending:** on the Ubuntu 26.04.1 LTS build VM with `ASIROS_UBUNTU_SUITE=resolute`, `build-packages.sh` (lintian clean), `build-rootfs.sh`, and `build-iso.sh` all exit 0. The rebuilt ISO passes the 17-check runtime suite (`qemu-runtime-checks.py`), UEFI and BIOS firmware boot to the login prompt, and idle RAM measures 236 MiB used (target 250 MiB). `resolute` is the default baseline from this point. The remaining gate item, verifying Qt 6.8+ and KWin 6 packages install and run in the image, is the first Phase 4 task and must pass before the ADE build.

---

## Consequences

- **Positive:** Zero wasted effort backporting Qt 6 / KWin 6; immediate, rock-solid Phase 2 CLI bootstrap today; 5-year support window through 2031 for final AsirOS 1.0.
- **Negative:** Requires validating package lists (`base/packages/*.list`) across both `noble` and `resolute` during the Phase 3 -> Phase 4 gate (mitigated by automated CI matrix testing).
