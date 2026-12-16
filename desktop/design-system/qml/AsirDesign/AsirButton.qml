import QtQuick
import QtQuick.Controls

AbstractButton {
    id: control
    property bool primary: false

    leftPadding: AsirTheme.spaceLg
    rightPadding: AsirTheme.spaceLg
    implicitWidth: Math.max(96, labelItem.implicitWidth + leftPadding + rightPadding)
    implicitHeight: 38
    focusPolicy: Qt.StrongFocus
    opacity: control.enabled ? 1.0 : 0.45

    Accessible.role: Accessible.Button
    Accessible.name: control.text

    background: Rectangle {
        radius: AsirTheme.radiusMd
        color: {
            if (control.primary) {
                return control.down ? Qt.darker(AsirTheme.accentHover, 1.08)
                     : control.hovered ? AsirTheme.accentHover
                     : AsirTheme.accent;
            }
            return control.down ? AsirTheme.border
                 : control.hovered ? AsirTheme.surfaceHover
                 : AsirTheme.surface;
        }
        border.width: control.primary ? 0 : 1
        border.color: AsirTheme.border

        // Distinct offset keyboard focus ring (WCAG 2.1 SC 2.4.7 compliant in Light & Dark)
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
        font.families: AsirTheme.fontFamilies
        font.pixelSize: AsirTheme.fontBody
        font.weight: control.primary ? Font.DemiBold : Font.Medium
        color: control.primary ? AsirTheme.textOnAccent : AsirTheme.textPrimary
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
