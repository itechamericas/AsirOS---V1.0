import QtQuick
import QtQuick.Controls

AbstractButton {
    id: control
    property bool primary: false
    // A checked toggle button (one choice of a segmented group) is drawn like a primary button.
    readonly property bool accented: primary || (checkable && checked)

    leftPadding: AsirTheme.spaceLg
    rightPadding: AsirTheme.spaceLg
    implicitWidth: Math.max(AsirTheme.easyMode ? 112 : 96, labelItem.implicitWidth + leftPadding + rightPadding)
    implicitHeight: AsirTheme.minControlHeight
    focusPolicy: Qt.StrongFocus
    opacity: control.enabled ? 1.0 : 0.45

    Accessible.role: Accessible.Button
    Accessible.name: control.text

    background: Rectangle {
        radius: AsirTheme.radiusMd
        color: {
            if (control.accented) {
                return control.down ? Qt.darker(AsirTheme.accentHover, 1.08)
                     : control.hovered ? AsirTheme.accentHover
                     : AsirTheme.accent;
            }
            return control.down ? AsirTheme.border
                 : control.hovered ? AsirTheme.surfaceHover
                 : AsirTheme.surface;
        }
        border.width: control.accented ? 0 : 1
        border.color: AsirTheme.border

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            visible: control.visualFocus
            color: "transparent"
            radius: parent.radius + 3
            border.width: 2
            border.color: AsirTheme.focusRing
        }

        Behavior on color {
            ColorAnimation { duration: AsirTheme.durationFast; easing.type: Easing.OutCubic }
        }
    }

    contentItem: Text {
        id: labelItem
        text: control.text
        font.family: AsirTheme.fontFamily
        font.pixelSize: AsirTheme.fontBody
        font.weight: control.accented ? Font.DemiBold : Font.Medium
        color: control.accented ? AsirTheme.textOnAccent : AsirTheme.textPrimary
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
