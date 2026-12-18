import QtQuick
import QtQuick.Controls

Menu {
    id: menu
    padding: 6
    implicitWidth: 210

    background: Rectangle {
        radius: AsirTheme.radiusLg
        color: AsirTheme.glassFillStrong
        border.width: 1
        border.color: AsirTheme.glassBorder
    }

    delegate: MenuItem {
        id: item
        implicitHeight: AsirTheme.easyMode ? 38 : 32
        leftPadding: 12
        rightPadding: 12

        contentItem: Text {
            text: item.text
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontBody
            color: item.enabled ? AsirTheme.textPrimary : AsirTheme.textMuted
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        background: Rectangle {
            radius: AsirTheme.radiusSm
            color: item.highlighted ? AsirTheme.accentSoft : "transparent"
        }
    }
}
