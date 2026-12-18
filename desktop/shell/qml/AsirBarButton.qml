// AsirOS 1.0 — a top-bar button: a rounded hover/active pill around an icon or custom content.
import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

AbstractButton {
    id: control
    property bool active: false
    property string iconName: ""
    property string tip: ""

    implicitHeight: 30
    implicitWidth: Math.max(30, (contentItem ? contentItem.implicitWidth : 0) + leftPadding + rightPadding)
    leftPadding: iconName !== "" ? 7 : 12
    rightPadding: leftPadding
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    Accessible.name: tip
    Accessible.role: Accessible.Button

    contentItem: Kirigami.Icon {
        implicitWidth: 16
        implicitHeight: 16
        isMask: true
        Kirigami.Theme.inherit: false
        Kirigami.Theme.textColor: AsirTheme.textPrimary
        color: AsirTheme.textPrimary
        source: control.iconName
        onColorChanged: { var s = source; source = ""; source = s; }
    }

    background: Rectangle {
        radius: 9
        color: control.active ? AsirTheme.accentSoft
             : control.down ? AsirTheme.glassBorder
             : control.hovered ? AsirTheme.glassFillSubtle : "transparent"
        border.width: control.active ? 1 : 0
        border.color: AsirTheme.accent
        Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }
    }
}
