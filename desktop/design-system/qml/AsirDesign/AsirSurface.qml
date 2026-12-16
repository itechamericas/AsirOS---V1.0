import QtQuick

Rectangle {
    id: surface
    property bool elevated: false
    property bool translucent: false

    color: (translucent && AsirTheme.blurEnabled)
        ? AsirTheme.surfaceTranslucent
        : (elevated ? AsirTheme.surfaceElevated : AsirTheme.surface)
    radius: AsirTheme.radiusLg
    border.width: 1
    border.color: AsirTheme.border

    Behavior on color {
        ColorAnimation { duration: AsirTheme.durationNormal; easing.type: Easing.OutCubic }
    }
}
