pragma Singleton
import QtQuick

QtObject {
    id: root

    // 9 Official AsirOS ADE Themes:
    // aurora (default), pearl, obsidian, emerald, sapphire, sandstone, crimson, monochrome, glass
    property string themeId: "aurora"
    property bool darkMode: true
    property bool autoThemeSchedule: false
    property int dayStartHour: 7
    property int nightStartHour: 19
    property bool reducedMotion: false

    // Configurable Asir Dock preferences (live, no config-file editing needed)
    property bool dockFloating: true
    property int dockSize: 62           // 52 Compact | 62 Standard | 72 Large
    property bool dockMagnify: true

    readonly property var officialThemes: [
        { id: "aurora",     name: "Asir Aurora",     tag: "Default",    dark: true,  canvas: "#080C18", surface: "#131C30", accent: "#4F8BFF", accentHover: "#70A3FF", accentKey: "sapphire" },
        { id: "pearl",      name: "Asir Pearl",      tag: "Light",      dark: false, canvas: "#F2F6FC", surface: "#FFFFFF", accent: "#2563EB", accentHover: "#1D4ED8", accentKey: "sapphire" },
        { id: "obsidian",   name: "Asir Obsidian",   tag: "OLED Dark",  dark: true,  canvas: "#030508", surface: "#111318", accent: "#38BDF8", accentHover: "#7DD3FC", accentKey: "sapphire" },
        { id: "emerald",    name: "Asir Emerald",    tag: "Forest",     dark: true,  canvas: "#061410", surface: "#0E241C", accent: "#10B981", accentHover: "#34D399", accentKey: "emerald" },
        { id: "sapphire",   name: "Asir Sapphire",   tag: "Ocean",      dark: true,  canvas: "#051124", surface: "#0C2140", accent: "#06B6D4", accentHover: "#22D3EE", accentKey: "sapphire" },
        { id: "sandstone",  name: "Asir Sandstone",  tag: "Warm Light", dark: false, canvas: "#F7F3EC", surface: "#FFFDF9", accent: "#B45309", accentHover: "#92400E", accentKey: "amber" },
        { id: "crimson",    name: "Asir Crimson",    tag: "Charcoal",   dark: true,  canvas: "#120B0E", surface: "#1F1318", accent: "#E11D48", accentHover: "#FB7185", accentKey: "crimson" },
        { id: "monochrome", name: "Asir Monochrome", tag: "Contrast",   dark: true,  canvas: "#000000", surface: "#141414", accent: "#FFFFFF", accentHover: "#E2E8F0", accentKey: "graphite" },
        { id: "glass",      name: "Asir Glass",      tag: "Adaptive",   dark: true,  canvas: "#0B1120", surface: "#162036", accent: "#F95700", accentHover: "#FF6D1F", accentKey: "asir" }
    ]

    readonly property var _themeMap: ({
        "aurora":     { dark: true,  canvas: "#080C18", surface: "#131C30", hover: "#1E2B46", elevated: "#1A253D", border: "#2A3A5A", borderSubtle: "#1D2A44", glassFill: "#B80D1426", glassStrong: "#DC0A1020", glassSubtle: "#5C1B2844" },
        "pearl":      { dark: false, canvas: "#F2F6FC", surface: "#FFFFFF", hover: "#E8EEF7", elevated: "#FFFFFF", border: "#CFD9E8", borderSubtle: "#E2E9F4", glassFill: "#DCFFFFFF", glassStrong: "#F2FFFFFF", glassSubtle: "#180F172A" },
        "obsidian":   { dark: true,  canvas: "#030508", surface: "#111318", hover: "#1C2029", elevated: "#171A21", border: "#262B36", borderSubtle: "#1A1E26", glassFill: "#CC07090D", glassStrong: "#EB05070A", glassSubtle: "#4D1E222B" },
        "emerald":    { dark: true,  canvas: "#061410", surface: "#0E241C", hover: "#17372B", elevated: "#132E24", border: "#1F4738", borderSubtle: "#163529", glassFill: "#B8081B15", glassStrong: "#DC061611", glassSubtle: "#5C16372B" },
        "sapphire":   { dark: true,  canvas: "#051124", surface: "#0C2140", hover: "#15325C", elevated: "#11294E", border: "#1E3F6E", borderSubtle: "#163056", glassFill: "#B8071730", glassStrong: "#DC051226", glassSubtle: "#5C14305A" },
        "sandstone":  { dark: false, canvas: "#F7F3EC", surface: "#FFFDF9", hover: "#EFE7DB", elevated: "#FFFFFF", border: "#DFD4C3", borderSubtle: "#ECE3D5", glassFill: "#E0FFFBF5", glassStrong: "#F4FFFDF9", glassSubtle: "#163B2A14" },
        "crimson":    { dark: true,  canvas: "#120B0E", surface: "#1F1318", hover: "#311E26", elevated: "#28181F", border: "#472936", borderSubtle: "#331D27", glassFill: "#B8190E13", glassStrong: "#DC140B0F", glassSubtle: "#5C351E28" },
        "monochrome": { dark: true,  canvas: "#000000", surface: "#141414", hover: "#262626", elevated: "#1C1C1C", border: "#525252", borderSubtle: "#333333", glassFill: "#E6080808", glassStrong: "#F5000000", glassSubtle: "#66303030" },
        "glass":      { dark: true,  canvas: "#0B1120", surface: "#162036", hover: "#223252", elevated: "#1D2A44", border: "#3B527A", borderSubtle: "#253552", glassFill: "#88101A30", glassStrong: "#BA0C1528", glassSubtle: "#481C2B4A" }
    })

    readonly property var _cur: _themeMap[themeId] || _themeMap["aurora"]
    readonly property string themeName: {
        for (var i = 0; i < officialThemes.length; ++i)
            if (officialThemes[i].id === themeId) return officialThemes[i].name;
        return "Asir Aurora";
    }

    function setTheme(id) {
        if (!_themeMap[id]) return;
        themeId = id;
        darkMode = _themeMap[id].dark;
        for (var i = 0; i < officialThemes.length; ++i) {
            if (officialThemes[i].id === id) {
                accentKey = officialThemes[i].accentKey;
                break;
            }
        }
    }

    function cycleTheme() {
        var idx = 0;
        for (var i = 0; i < officialThemes.length; ++i)
            if (officialThemes[i].id === themeId) { idx = i; break; }
        setTheme(officialThemes[(idx + 1) % officialThemes.length].id);
    }

    onDarkModeChanged: {
        if (_cur.dark !== darkMode)
            themeId = darkMode ? "aurora" : "pearl";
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
    property string accentKey: "asir"
    property string activeLocale: "en_US"

    readonly property bool isRtl: activeLocale.startsWith("fa") || activeLocale.startsWith("ar")

    readonly property color canvas: _cur.canvas
    readonly property color surface: _cur.surface
    readonly property color surfaceHover: _cur.hover
    readonly property color surfaceElevated: _cur.elevated
    readonly property color surfaceTranslucent: darkMode ? "#C4101828" : "#E0FFFFFF"

    // Glassmorphism surface palette (adaptive fallback when blur is off)
    readonly property color glassFill: blurEnabled ? _cur.glassFill : _cur.surface
    readonly property color glassFillStrong: blurEnabled ? _cur.glassStrong : _cur.surface
    readonly property color glassFillSubtle: _cur.glassSubtle
    readonly property color glassBorder: darkMode ? (themeId === "monochrome" ? "#88FFFFFF" : "#28FFFFFF") : "#300F172A"
    readonly property color glassBorderSubtle: darkMode ? "#18FFFFFF" : "#220F172A"
    readonly property color glassHighlightTop: darkMode ? "#30FFFFFF" : "#E6FFFFFF"
    readonly property color glassHighlightBottom: darkMode ? "#00FFFFFF" : "#00FFFFFF"
    readonly property color glassShadow: darkMode ? "#7A000000" : "#240F172A"

    readonly property color border: _cur.border
    readonly property color borderSubtle: _cur.borderSubtle

    readonly property color textPrimary: darkMode ? "#F8FAFC" : "#0F172A"
    readonly property color textSecondary: darkMode ? "#CBD5E1" : "#334155"
    readonly property color textMuted: darkMode ? "#94A3B8" : "#59677A"
    readonly property color textOnAccent: (themeId === "monochrome" && accentKey === "graphite") ? "#000000" : "#FFFFFF"

    readonly property color success: darkMode ? "#34D399" : "#059669"
    readonly property color warning: darkMode ? "#FBBF24" : "#D97706"
    readonly property color danger: darkMode ? "#FB7185" : "#E11D48"

    readonly property color accent: {
        if (themeId === "monochrome") return "#FFFFFF";
        const map = {
            "asir":     darkMode ? "#F95700" : "#EA580C",
            "sapphire": darkMode ? "#4C8DFF" : "#2563EB",
            "emerald":  darkMode ? "#10B981" : "#059669",
            "amber":    darkMode ? "#F59E0B" : "#B45309",
            "amethyst": darkMode ? "#8B5CF6" : "#7C3AED",
            "crimson":  darkMode ? "#E11D48" : "#BE123C",
            "graphite": darkMode ? "#64748B" : "#334155"
        };
        return map[accentKey] || (darkMode ? "#F95700" : "#EA580C");
    }

    readonly property color accentHover: {
        if (themeId === "monochrome") return "#E2E8F0";
        const map = {
            "asir":     darkMode ? "#FF6D1F" : "#C2410C",
            "sapphire": darkMode ? "#6AA1FF" : "#1D4ED8",
            "emerald":  darkMode ? "#34D399" : "#047857",
            "amber":    darkMode ? "#FBBF24" : "#92400E",
            "amethyst": darkMode ? "#A78BFA" : "#6D28D9",
            "crimson":  darkMode ? "#FB7185" : "#9F1239",
            "graphite": darkMode ? "#94A3B8" : "#1E293B"
        };
        return map[accentKey] || (darkMode ? "#FF6D1F" : "#C2410C");
    }

    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, darkMode ? 0.22 : 0.14)
    readonly property color accentGlow: Qt.rgba(accent.r, accent.g, accent.b, darkMode ? 0.42 : 0.25)

    readonly property color focusRing: darkMode ? "#7AB0FF" : "#0F172A"

    readonly property string fontFamily: isRtl ? "Vazirmatn" : "Inter"
    readonly property list<string> fontFamilies: isRtl
        ? ["Vazirmatn", "Noto Sans Arabic", "Noto Naskh Arabic", "Inter", "sans-serif"]
        : ["Inter", "Noto Sans", "Ubuntu", "Vazirmatn", "sans-serif"]
    readonly property string fontMono: "JetBrains Mono"

    readonly property int fontDisplay: 28
    readonly property int fontTitle: 20
    readonly property int fontHeading: 16
    readonly property int fontBody: 14
    readonly property int fontCaption: 12

    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 16
    readonly property int spaceXl: 24
    readonly property int spaceXxl: 32

    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 16
    readonly property int radiusXl: 22

    readonly property int durationFast: reducedMotion ? 0 : 120
    readonly property int durationNormal: reducedMotion ? 0 : 200
    readonly property int durationSlow: reducedMotion ? 0 : 300
}
