// AsirOS 1.0 — ADE toggle switch: accent track, sliding knob, keyboard focus ring.
import QtQuick
import QtQuick.Controls
import AsirDesign 1.0

Switch {
    id: control
    padding: 0
    implicitWidth: 44
    implicitHeight: 24
    hoverEnabled: true

    indicator: Rectangle {
        anchors.fill: parent
        radius: height / 2
        opacity: control.enabled ? 1 : 0.45
        color: control.checked ? AsirTheme.accent
             : control.hovered ? AsirTheme.surfaceHover : AsirTheme.glassFillSubtle
        border.width: control.checked ? 0 : 1
        border.color: AsirTheme.glassBorder
        Behavior on color { ColorAnimation { duration: AsirTheme.durationNormal } }

        Rectangle {
            width: 18; height: 18; radius: 9
            y: 3
            x: control.checked ? parent.width - width - 3 : 3
            color: "#FFFFFF"
            Behavior on x { NumberAnimation { duration: AsirTheme.durationNormal; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: height / 2
            color: "transparent"
            border.width: 2
            border.color: AsirTheme.accent
            visible: control.visualFocus
        }
    }

    contentItem: Item {}
}
