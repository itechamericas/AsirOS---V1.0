pragma Singleton
import QtQuick

QtObject {
    id: root

    // AsirOS ADE 1.0 — Asir Fusion Design System
    // Five official Fusion themes:
    //   fusion-light    : Pearl-white surfaces, glacier-blue accents, soft neutral backgrounds
    //   fusion-midnight : Deep navy & graphite surfaces, subtle platinum-blue accents (default)
    //   fusion-aurora   : Emerald, turquoise & soft natural dark surfaces
    //   fusion-graphite : Monochromatic enterprise & developer dark theme
    //   fusion-adaptive : Adapts accent & surface tint to wallpaper, system mode & preferences
    property string themeId: "fusion-midnight"
    property bool darkMode: true
    property bool autoThemeSchedule: false
    property int dayStartHour: 7
    property int nightStartHour: 19
    property bool reducedMotion: false
    property real animationSpeed: 1.0      // 0.0 off | 0.6 brisk | 1.0 standard | 1.4 relaxed
    property real textScale: 1.0           // 0.9 .. 1.4
    property real transparencyLevel: 0.86  // subtle transparency (0.0 opaque .. 1.0 refined frost)
    property bool highContrast: false

    // Asir Easy Mode: larger controls, clear text labels, simplified chrome
    property bool easyMode: false

    // Asir Adaptive Taskbar configuration
    property string taskbarPosition: "bottom"      // bottom | top | left | right
    property string taskbarDensity: "comfortable"  // compact | comfortable | spacious
    property bool dockFloating: true
    property int dockSize: easyMode ? 70
                         : taskbarDensity === "compact" ? 50
                         : taskbarDensity === "spacious" ? 68
                         : 58
    property bool dockMagnify: false

    // Adaptive wallpaper color (used when themeId === "fusion-adaptive")
    property color adaptiveWallpaperAccent: "#38BDF8"

    readonly property var fusionThemes: [
        { id: "fusion-light",    name: "Fusion Light",    tag: "Pearl & Glacier",  dark: false, canvas: "#EDF1F7", surface: "#FFFFFF", accent: "#0369A1", accentHover: "#075985", accentKey: "glacier" },
        { id: "fusion-midnight", name: "Fusion Midnight", tag: "Default",          dark: true,  canvas: "#0B111E", surface: "#141D2F", accent: "#60A5FA", accentHover: "#93C5FD", accentKey: "platinum" },
        { id: "fusion-aurora",   name: "Fusion Aurora",   tag: "Emerald & Teal",   dark: true,  canvas: "#071615", surface: "#0F2624", accent: "#14B8A6", accentHover: "#2DD4BF", accentKey: "emerald" },
        { id: "fusion-graphite", name: "Fusion Graphite", tag: "Enterprise Mono",  dark: true,  canvas: "#111317", surface: "#1A1E25", accent: "#CBD5E1", accentHover: "#F1F5F9", accentKey: "graphite" },
        { id: "fusion-adaptive", name: "Fusion Adaptive", tag: "Dynamic",          dark: true,  canvas: "#0D1320", surface: "#161F30", accent: "#38BDF8", accentHover: "#7DD3FC", accentKey: "adaptive" }
    ]

    // Alias officialThemes -> fusionThemes for shell consumers
    readonly property var officialThemes: fusionThemes

    // Legacy theme id aliases preserved so existing user configs migrate cleanly without reset
    readonly property var _legacyAliases: ({
        "aurora":     "fusion-aurora",
        "pearl":      "fusion-light",
        "obsidian":   "fusion-midnight",
        "emerald":    "fusion-aurora",
        "sapphire":   "fusion-midnight",
        "sandstone":  "fusion-light",
        "crimson":    "fusion-midnight",
        "monochrome": "fusion-graphite",
        "glass":      "fusion-adaptive"
    })

    readonly property var _themeMap: ({
        "fusion-light":    { dark: false, canvas: "#EDF1F7", surface: "#FFFFFF", hover: "#E6ECF5", elevated: "#FFFFFF", border: "#CBD5E1", borderSubtle: "#DDE5F0", glassFill: "#E8FFFFFF", glassStrong: "#F6FFFFFF", glassSubtle: "#140F172A" },
        "fusion-midnight": { dark: true,  canvas: "#0B111E", surface: "#141D2F", hover: "#1E2B42", elevated: "#1A253A", border: "#2B3B58", borderSubtle: "#1E2C44", glassFill: "#D4111A2B", glassStrong: "#EC0D1422", glassSubtle: "#521E2D47" },
        "fusion-aurora":   { dark: true,  canvas: "#071615", surface: "#0F2624", hover: "#163835", elevated: "#13302D", border: "#214E49", borderSubtle: "#173A36", glassFill: "#D00B1E1C", glassStrong: "#EA081816", glassSubtle: "#52163835" },
        "fusion-graphite": { dark: true,  canvas: "#111317", surface: "#1A1E25", hover: "#252A34", elevated: "#20252E", border: "#353C4A", borderSubtle: "#272D38", glassFill: "#DC15181E", glassStrong: "#F0111419", glassSubtle: "#52252A34" },
        "fusion-adaptive": { dark: true,  canvas: "#0D1320", surface: "#161F30", hover: "#212E47", elevated: "#1C273D", border: "#2E3F5E", borderSubtle: "#202E46", glassFill: "#CE121A2A", glassStrong: "#EA0E1522", glassSubtle: "#501F2E48" }
    })

    readonly property string _resolvedId: _themeMap[themeId] ? themeId : (_legacyAliases[themeId] || "fusion-midnight")
    readonly property var _cur: _themeMap[_resolvedId] || _themeMap["fusion-midnight"]

    readonly property string themeName: {
        for (var i = 0; i < fusionThemes.length; ++i)
            if (fusionThemes[i].id === _resolvedId) return fusionThemes[i].name;
        return "Fusion Midnight";
    }

    function setTheme(id) {
        var resolved = _themeMap[id] ? id : _legacyAliases[id];
        if (!resolved) return;
        themeId = resolved;
        if (resolved !== "fusion-adaptive")
            darkMode = _themeMap[resolved].dark;
        for (var i = 0; i < fusionThemes.length; ++i) {
            if (fusionThemes[i].id === resolved) {
                accentKey = fusionThemes[i].accentKey;
                break;
            }
        }
    }

    function setAdaptiveAccent(col) {
        adaptiveWallpaperAccent = col;
    }

    function cycleTheme() {
        var idx = 0;
        for (var i = 0; i < fusionThemes.length; ++i)
            if (fusionThemes[i].id === _resolvedId) { idx = i; break; }
        setTheme(fusionThemes[(idx + 1) % fusionThemes.length].id);
    }

    onDarkModeChanged: {
        if (_resolvedId !== "fusion-adaptive" && _cur.dark !== darkMode)
            themeId = darkMode ? "fusion-midnight" : "fusion-light";
    }

    function applyScheduledTheme(hour) {
        if (!autoThemeSchedule)
            return;
        darkMode = (hour < dayStartHour || hour >= nightStartHour);
    }

    property bool blurEnabled: true
    property bool nightLight: false
    property bool doNotDisturb: false
    property bool focusMode: false
    property bool edgeDock: false
    onFocusModeChanged: if (focusMode) doNotDisturb = true
    property string accentKey: "platinum"
    property string activeLocale: "en_US"

    readonly property bool isRtl: activeLocale.startsWith("fa") || activeLocale.startsWith("ar")

    readonly property color canvas: (_resolvedId === "fusion-adaptive" && !darkMode) ? "#EDF1F7" : _cur.canvas
    readonly property color surface: (_resolvedId === "fusion-adaptive" && !darkMode) ? "#FFFFFF" : _cur.surface
    readonly property color surfaceHover: (_resolvedId === "fusion-adaptive" && !darkMode) ? "#E6ECF5" : _cur.hover
    readonly property color surfaceElevated: (_resolvedId === "fusion-adaptive" && !darkMode) ? "#FFFFFF" : _cur.elevated
    readonly property color surfaceTranslucent: darkMode ? "#D4111A2B" : "#E8FFFFFF"

    // Refined Fusion layered surfaces (subtle transparency, never cluttered)
    readonly property color glassFill: (blurEnabled && transparencyLevel > 0.05) ? _cur.glassFill : surface
    readonly property color glassFillStrong: (blurEnabled && transparencyLevel > 0.05) ? _cur.glassStrong : surface
    readonly property color glassFillSubtle: _cur.glassSubtle
    readonly property color glassBorder: highContrast ? (darkMode ? "#CCFFFFFF" : "#CC0F172A")
                                       : darkMode ? "#26FFFFFF" : "#260F172A"
    readonly property color glassBorderSubtle: darkMode ? "#16FFFFFF" : "#1A0F172A"
    readonly property color glassHighlightTop: darkMode ? "#22FFFFFF" : "#D8FFFFFF"
    readonly property color glassHighlightBottom: "#00FFFFFF"
    readonly property color glassShadow: darkMode ? "#66000000" : "#1C0F172A"

    readonly property color border: highContrast ? (darkMode ? "#94A3B8" : "#334155") : _cur.border
    readonly property color borderSubtle: _cur.borderSubtle

    readonly property color textPrimary: darkMode ? "#F8FAFC" : "#0F172A"
    readonly property color textSecondary: darkMode ? "#CBD5E1" : "#334155"
    readonly property color textMuted: darkMode ? "#94A3B8" : "#5B6B7F"
    readonly property color textOnAccent: (darkMode && (_resolvedId === "fusion-graphite" || _resolvedId === "fusion-midnight" || _resolvedId === "fusion-adaptive")) ? "#0B111E" : "#FFFFFF"

    readonly property color success: darkMode ? "#34D399" : "#059669"
    readonly property color warning: darkMode ? "#FBBF24" : "#D97706"
    readonly property color danger: darkMode ? "#FB7185" : "#DC2626"

    readonly property color accent: {
        if (_resolvedId === "fusion-adaptive" || accentKey === "adaptive")
            return adaptiveWallpaperAccent;
        if (_resolvedId === "fusion-graphite" && accentKey === "graphite")
            return darkMode ? "#E2E8F0" : "#334155";
        const map = {
            "glacier":  darkMode ? "#38BDF8" : "#0284C7",
            "platinum": darkMode ? "#60A5FA" : "#1D63ED",
            "sapphire": darkMode ? "#4C8DFF" : "#2563EB",
            "emerald":  darkMode ? "#14B8A6" : "#0D9488",
            "asir":     darkMode ? "#F97316" : "#EA580C",
            "amber":    darkMode ? "#F59E0B" : "#B45309",
            "amethyst": darkMode ? "#8B5CF6" : "#7C3AED",
            "crimson":  darkMode ? "#E11D48" : "#BE123C",
            "graphite": darkMode ? "#94A3B8" : "#334155"
        };
        return map[accentKey] || (darkMode ? "#60A5FA" : "#0284C7");
    }

    readonly property color accentHover: {
        if (_resolvedId === "fusion-adaptive" || accentKey === "adaptive")
            return darkMode ? Qt.lighter(adaptiveWallpaperAccent, 1.15) : Qt.darker(adaptiveWallpaperAccent, 1.12);
        const map = {
            "glacier":  darkMode ? "#7DD3FC" : "#0369A1",
            "platinum": darkMode ? "#93C5FD" : "#1552CC",
            "sapphire": darkMode ? "#6AA1FF" : "#1D4ED8",
            "emerald":  darkMode ? "#2DD4BF" : "#0F766E",
            "asir":     darkMode ? "#FB923C" : "#C2410C",
            "amber":    darkMode ? "#FBBF24" : "#92400E",
            "amethyst": darkMode ? "#A78BFA" : "#6D28D9",
            "crimson":  darkMode ? "#FB7185" : "#9F1239",
            "graphite": darkMode ? "#CBD5E1" : "#1E293B"
        };
        return map[accentKey] || (darkMode ? "#93C5FD" : "#0369A1");
    }

    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, darkMode ? 0.20 : 0.13)
    readonly property color accentGlow: Qt.rgba(accent.r, accent.g, accent.b, darkMode ? 0.34 : 0.20)
    readonly property color focusRing: darkMode ? "#93C5FD" : "#0F172A"

    readonly property string fontFamily: isRtl ? "Vazirmatn" : "Inter"
    readonly property list<string> fontFamilies: isRtl
        ? ["Vazirmatn", "Noto Sans Arabic", "Noto Naskh Arabic", "Inter", "sans-serif"]
        : ["Inter", "Noto Sans", "Ubuntu", "Vazirmatn", "sans-serif"]
    readonly property string fontMono: "JetBrains Mono"

    readonly property real _scale: Math.max(0.85, Math.min(1.5, textScale * (easyMode ? 1.12 : 1.0)))
    readonly property int fontDisplay: Math.round(28 * _scale)
    readonly property int fontTitle: Math.round(20 * _scale)
    readonly property int fontHeading: Math.round(16 * _scale)
    readonly property int fontBody: Math.round(14 * _scale)
    readonly property int fontCaption: Math.round(12 * _scale)

    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 16
    readonly property int spaceXl: 24
    readonly property int spaceXxl: 32

    readonly property int radiusSm: 8
    readonly property int radiusMd: 10
    readonly property int radiusLg: 14
    readonly property int radiusXl: 18

    readonly property int minControlHeight: easyMode ? 44 : 36

    readonly property int durationFast: (reducedMotion || animationSpeed <= 0) ? 0 : Math.round(110 * animationSpeed)
    readonly property int durationNormal: (reducedMotion || animationSpeed <= 0) ? 0 : Math.round(180 * animationSpeed)
    readonly property int durationSlow: (reducedMotion || animationSpeed <= 0) ? 0 : Math.round(260 * animationSpeed)
}
