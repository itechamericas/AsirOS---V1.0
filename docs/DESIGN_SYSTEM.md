# AsirOS 1.0 — Asir Design System Specification

The **Asir Design System** defines the visual language, interaction standards, theming architecture, internationalization rules, and accessibility guarantees shared across the **Asir Desktop Environment (ADE)** and all native AsirOS Qt 6 / QML applications.

---

## 1. Visual Identity & Aesthetic Principles

- **Calm Precision:** Clean surface hierarchy, crisp legibility, generous breathing room, and disciplined use of depth.
- **Tactile Modernity:** Rounded geometry (`12px` windows, `10px` cards, `8px` controls, `999px` pills), subtle elevation shadows, translucent frosted panels (`alpha: 0.78–0.86`) with **optional** GPU-friendly background blur that automatically disables on software rendering or Low-Power mode.
- **Performance First:** Never sacrifice 60+ FPS frame pacing or laptop battery life for gratuitous animations. All transitions honor `reducedMotion`.

---

## 2. Color System (`desktop/design-system/tokens/tokens.json`)

- **Light Mode ("Asir Dawn"):** Warm alabaster canvas (`#F5F7FA`), elevated white cards (`#FFFFFF`), high-contrast slate ink (`#0F172A`), primary sapphire accent (`#1D63ED`).
- **Dark Mode ("Asir Night"):** Deep obsidian-slate canvas (`#0B101B`), elevated surfaces (`#131B2B` / `#1B2538`), crisp mist ink (`#F1F5F9`), luminous azure accent (`#4C8DFF`).
- **Custom Accent Presets:** Sapphire Blue (default), Emerald, Amber, Amethyst, Crimson, Graphite — all audited for **WCAG 2.1 AA** contrast (`>= 4.5:1` for normal text, `>= 3:1` for large text and UI controls).
- **Automatic Theme Switching:** Supports Light, Dark, and Auto (sunrise/sunset or scheduled time via D-Bus portal `org.freedesktop.appearance.color-scheme`).

---

## 3. Typography & Bilingual Script Harmony

- **Latin UI Font Stack:** `Inter`, `Noto Sans`, `Ubuntu`, sans-serif.
- **Persian / Dari & Arabic UI Font Stack:** `Vazirmatn`, `Noto Sans Arabic`, `Noto Naskh Arabic` — ensuring crisp glyph shaping, zero clipped diacritics, and balanced line-height (`1.45`–`1.6`).
- **Monospace Font Stack:** `JetBrains Mono`, `Noto Sans Mono`, monospace.
- **Type Scale:** Display `28px`, Title `20px`, Heading `16px`, Body `14px`, Caption `12px`, Micro `11px` (scales dynamically with system text scaling 100%–200%).

---

## 4. Internationalization & RTL/LTR Layout Rules

AsirOS supports **English (`en`)**, **Persian/Dari (`fa`)**, **Arabic (`ar`)**, and additional languages as first-class citizens:
- Every QML root view binds `LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft` and `LayoutMirroring.childrenInherit: true`.
- Use logical spacing (`anchors.left` mirrored cleanly or `RowLayout`/`GridLayout` with `Layout.alignment`) rather than hardcoded pixel coordinates.
- Directional icons (back/forward arrows, chevrons, sidebars) mirror automatically in RTL; non-directional icons (clocks, checkmarks, media play, brand emblem) do NOT mirror.
- Dates, calendars (Gregorian + Solar Hijri / Jalali option for Persian/Dari), and numeral styles respect locale preferences.

---

## 5. Spacing, Elevation & Motion

- **Base Grid:** `4px` spatial unit (`4, 8, 12, 16, 20, 24, 32, 48`).
- **Motion Durations:**
  - Micro feedback (hover/press): `100ms` (`OutCubic`)
  - Standard control / panel reveal: `180ms` (`OutCubic`)
  - Window / overlay transition: `240ms` (`OutQuint`)
  - Reduced Motion (`AsirTheme.reducedMotion === true`): all durations clamp to `0ms` (instant state transitions).

---

## 6. Accessibility Requirements (Mandatory for Every Native Component)

1. Full keyboard navigation (`Tab` / `Shift+Tab` / arrow keys) with visible `2px` high-contrast focus rings.
2. Semantic `Accessible.role`, `Accessible.name`, and `Accessible.description` on every interactive QML control.
3. Minimum pointer/touch target size of `36x36px` (`44x44px` on touch devices).
4. High-contrast mode & reduced-motion toggle accessible from First-Run (`Asir Welcome`), Login Screen, and `Asir Settings`.
