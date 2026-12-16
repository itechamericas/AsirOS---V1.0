# ADR-0002: Asir Desktop Environment (ADE) Compositor & UI Toolkit

- **Status:** Accepted
- **Date:** 2026-12-15
- **Roles:** Senior Desktop Environment Engineer, Senior Graphics Engineer, Senior UI/UX Engineer

---

## Context

AsirOS 1.0 requires an original, modern, lightweight, secure desktop environment (**Asir Desktop Environment — ADE**) with Wayland-first rendering, XWayland compatibility, HiDPI fractional scaling, multi-monitor support, smooth animations, Light/Dark modes, RTL/LTR layout support (English, Persian/Dari, Arabic), and accessibility.

We evaluated three compositor options:
1. **Write a custom Wayland compositor** (from scratch or directly on `wlroots` / `Smithay`).
2. **Adopt Mutter (GNOME)** with custom GTK4/libadwaita shell.
3. **Adopt KWin Wayland** with a modular **Qt 6 / QML** shell built on the Asir Design System.

---

## Decision

Adopt **KWin Wayland** as the display compositor paired with an original, modular **Qt 6 + QML** shell (`desktop/shell`, `desktop/dock`, `desktop/launcher`, `desktop/notifications`, `desktop/quick-settings`, `desktop/design-system`).

### Justification
- **Avoids Reinventing Fragile Graphics Plumbing:** Writing a production Wayland compositor from scratch that handles Intel, AMD, NVIDIA explicit sync, fractional scaling, DRM lease, color management, XWayland, touchpad gestures, accessibility (AT-SPI), and screen casting (`xdg-desktop-portal` + PipeWire) takes multi-year dedicated compositor teams.
- **Native Qt 6 / QML Synergy:** KWin shares the Qt 6 rendering stack, supports hardware-accelerated translucent blur (`KWindowEffects`), rounded corners, smooth animations, window snapping/tiling, and virtual desktops natively.
- **First-Class RTL & Accessibility:** Qt Quick provides built-in `LayoutMirroring.enabled`, Unicode bidirectional text shaping (HarfBuzz/ICU) for Persian/Dari and Arabic, and Qt Accessibility (`Accessible.*`) hooks for screen readers.
- **Modular Maintainability:** Each ADE component runs as an isolated module or layer-shell surface, enabling independent testing, crash recovery, and clean separation from KWin updates.

---

## Alternatives Rejected
- **Custom wlroots/Smithay compositor:** Too much low-level GPU/NVIDIA/input maintenance burden for a 1.0 release; violates Engineering Rule 15 (prefer proven solutions).
- **Mutter + GTK4:** Misaligned with the Qt 6 / QML requirement across ADE and native applications (including Calamares installer).

---

## Consequences
- Requires Ubuntu 26.04 LTS (`resolute`) at Phase 4 for native KWin 6 + Qt 6.8+ (see ADR-0001).
- GTK/GNOME and Electron apps will be styled harmoniously via `xdg-desktop-portal`, Adwaita/Breeze-compatible theme tokens, and Fontconfig defaults so third-party apps feel cohesive.
