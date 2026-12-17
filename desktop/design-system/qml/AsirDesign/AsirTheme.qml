pragma Singleton
import QtQuick

QtObject {
    id: root

    property bool darkMode: true
    property bool autoThemeSchedule: false
    property int dayStartHour: 7
    property int nightStartHour: 19
    property bool reducedMotion: false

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
    property string accentKey: "sapphire"
    property string activeLocale: "en_US"

    readonly property bool isRtl: activeLocale.startsWith("fa") || activeLocale.startsWith("ar")

    readonly property color canvas: darkMode ? "#070B14" : "#ECF3FC"
    readonly property color surface: darkMode ? "#131B2B" : "#FFFFFF"
    readonly property color surfaceHover: darkMode ? "#223047" : "#EEF2F7"
    readonly property color surfaceElevated: darkMode ? "#1B2538" : "#FFFFFF"
    readonly property color surfaceTranslucent: darkMode ? "#B8101828" : "#CCFFFFFF"

    // Glassmorphism surface palette (KDE Plasma 6 / Dawn frosted glass)
    readonly property color glassFill: darkMode ? "#8C0E1626" : "#B8FFFFFF"
    readonly property color glassFillStrong: darkMode ? "#BA0C1322" : "#DCFFFFFF"
    readonly property color glassFillSubtle: darkMode ? "#52141E33" : "#78FFFFFF"
    readonly property color glassBorder: darkMode ? "#30FFFFFF" : "#B8FFFFFF"
    readonly property color glassBorderSubtle: darkMode ? "#1AFFFFFF" : "#400F172A"
    readonly property color glassHighlightTop: darkMode ? "#38FFFFFF" : "#E6FFFFFF"
    readonly property color glassHighlightBottom: darkMode ? "#00FFFFFF" : "#00FFFFFF"
    readonly property color glassShadow: darkMode ? "#75000000" : "#260F172A"

    readonly property color border: darkMode ? "#2A3852" : "#D8E0EC"
    readonly property color borderSubtle: darkMode ? "#1E2A40" : "#E6ECF5"

    readonly property color textPrimary: darkMode ? "#F8FAFC" : "#0F172A"
    readonly property color textSecondary: darkMode ? "#CBD5E1" : "#334155"
    readonly property color textMuted: darkMode ? "#94A3B8" : "#59677A"
    readonly property color textOnAccent: "#FFFFFF"

    readonly property color success: darkMode ? "#34D399" : "#059669"
    readonly property color warning: darkMode ? "#FBBF24" : "#D97706"
    readonly property color danger: darkMode ? "#FB7185" : "#E11D48"

    readonly property color accent: {
        const map = {
            "sapphire": darkMode ? "#4C8DFF" : "#2563EB",
            "emerald":  darkMode ? "#10B981" : "#059669",
            "amber":    darkMode ? "#F59E0B" : "#D97706",
            "amethyst": darkMode ? "#8B5CF6" : "#7C3AED",
            "crimson":  darkMode ? "#F43F5E" : "#E11D48",
            "graphite": darkMode ? "#64748B" : "#334155"
        };
        return map[accentKey] || (darkMode ? "#4C8DFF" : "#2563EB");
    }

    readonly property color accentHover: {
        const map = {
            "sapphire": darkMode ? "#6AA1FF" : "#1D4ED8",
            "emerald":  darkMode ? "#34D399" : "#047857",
            "amber":    darkMode ? "#FBBF24" : "#B45309",
            "amethyst": darkMode ? "#A78BFA" : "#6D28D9",
            "crimson":  darkMode ? "#FB7185" : "#BE123C",
            "graphite": darkMode ? "#94A3B8" : "#1E293B"
        };
        return map[accentKey] || (darkMode ? "#6AA1FF" : "#1D4ED8");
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
