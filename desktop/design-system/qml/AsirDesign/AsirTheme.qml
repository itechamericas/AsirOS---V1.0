pragma Singleton
import QtQuick

QtObject {
    id: root

    property bool darkMode: true
    property bool reducedMotion: false
    property bool blurEnabled: true
    property string accentKey: "sapphire"
    property string activeLocale: "en_US"

    readonly property bool isRtl: activeLocale.startsWith("fa") || activeLocale.startsWith("ar")

    readonly property color canvas: darkMode ? "#0B101B" : "#F5F7FA"
    readonly property color surface: darkMode ? "#131B2B" : "#FFFFFF"
    readonly property color surfaceHover: darkMode ? "#223047" : "#EEF2F7"
    readonly property color surfaceElevated: darkMode ? "#1B2538" : "#FFFFFF"
    readonly property color surfaceTranslucent: darkMode ? "#CC131B2B" : "#D9FFFFFF"
    readonly property color border: darkMode ? "#2A3852" : "#D8E0EC"
    readonly property color borderSubtle: darkMode ? "#1E2A40" : "#E6ECF5"

    readonly property color textPrimary: darkMode ? "#F1F5F9" : "#0F172A"
    readonly property color textSecondary: darkMode ? "#CBD5E1" : "#475569"
    readonly property color textMuted: darkMode ? "#94A3B8" : "#59677A"
    readonly property color textOnAccent: darkMode ? "#0B101B" : "#FFFFFF"

    readonly property color accent: {
        const map = {
            "sapphire": darkMode ? "#4C8DFF" : "#1D63ED",
            "emerald":  darkMode ? "#34D399" : "#0D7A55",
            "amber":    darkMode ? "#FBBF24" : "#B45309",
            "amethyst": darkMode ? "#A78BFA" : "#6D28D9",
            "crimson":  darkMode ? "#FB7185" : "#BE123C",
            "graphite": darkMode ? "#94A3B8" : "#334155"
        };
        return map[accentKey] || (darkMode ? "#4C8DFF" : "#1D63ED");
    }

    readonly property color accentHover: {
        const map = {
            "sapphire": darkMode ? "#6AA1FF" : "#1552CC",
            "emerald":  darkMode ? "#6EE7B7" : "#0A6143",
            "amber":    darkMode ? "#FCD34D" : "#92400E",
            "amethyst": darkMode ? "#C4B5FD" : "#5B21B6",
            "crimson":  darkMode ? "#FDA4AF" : "#9F1239",
            "graphite": darkMode ? "#CBD5E1" : "#1E293B"
        };
        return map[accentKey] || (darkMode ? "#6AA1FF" : "#1552CC");
    }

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

    readonly property int radiusSm: 6
    readonly property int radiusMd: 8
    readonly property int radiusLg: 12
    readonly property int radiusXl: 16

    readonly property int durationFast: reducedMotion ? 0 : 100
    readonly property int durationNormal: reducedMotion ? 0 : 180
    readonly property int durationSlow: reducedMotion ? 0 : 240
}
