import QtQuick
import QtQuick.Controls

AbstractButton {
    id: toggle
    checkable: true
    implicitWidth: AsirTheme.easyMode ? 52 : 44
    implicitHeight: AsirTheme.easyMode ? 28 : 24
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.CheckBox
    Accessible.checked: toggle.checked

    background: Rectangle {
        radius: height / 2
        color: toggle.checked ? AsirTheme.accent : AsirTheme.surfaceHover
        border.width: 1
        border.color: toggle.checked ? AsirTheme.accent : AsirTheme.border
        Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            visible: toggle.visualFocus
            color: "transparent"
            radius: parent.radius + 3
            border.width: 2
            border.color: AsirTheme.focusRing
        }

        Rectangle {
            width: parent.height - 6
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: toggle.checked ? parent.width - width - 3 : 3
            color: toggle.checked ? AsirTheme.textOnAccent : AsirTheme.textSecondary
            Behavior on x { NumberAnimation { duration: AsirTheme.durationFast; easing.type: Easing.OutCubic } }
        }
    }
}
