// AsirOS 1.0 — one dock icon: hover lift, running dots, active glow, tooltip, context menu.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

Item {
    id: item
    property string label: ""
    property string iconName: ""
    property var iconSource: null       // QIcon from TasksModel; wins over iconName
    property bool symbolic: false
    property bool running: false
    property bool active: false
    property bool attention: false
    property bool canClose: false
    signal activated()
    signal newInstance()
    signal closeRequested()

    Layout.preferredWidth: visible ? 50 : 0
    Layout.preferredHeight: 50
    implicitWidth: 50
    implicitHeight: 50

    Rectangle {
        id: tile
        anchors.centerIn: parent
        anchors.verticalCenterOffset: mouse.containsMouse ? -3 : -1
        width: 44; height: 44
        radius: 13
        color: item.active ? AsirTheme.accentSoft
             : mouse.containsMouse ? AsirTheme.glassFillSubtle : "transparent"
        border.width: item.active || item.attention ? 1 : 0
        border.color: item.attention ? AsirTheme.warning : AsirTheme.accent
        scale: mouse.pressed ? 0.90 : (AsirTheme.dockMagnify && mouse.containsMouse) ? 1.10 : 1.0
        Behavior on scale { NumberAnimation { duration: AsirTheme.durationFast; easing.type: Easing.OutCubic } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: AsirTheme.durationFast; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }

        ToolTip.visible: mouse.containsMouse && item.label.length > 0
        ToolTip.text: item.label
        ToolTip.delay: 300

        Kirigami.Icon {
            anchors.centerIn: parent
            width: item.symbolic ? 22 : 32
            height: width
            source: item.iconSource ? item.iconSource : item.iconName
            isMask: item.symbolic
            Kirigami.Theme.inherit: false
            Kirigami.Theme.textColor: AsirTheme.textPrimary
            color: AsirTheme.textPrimary
            fallback: "application-x-executable"
        }
    }

    // Running indicator
    Rectangle {
        visible: item.running
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -3
        width: item.active ? 14 : 5
        height: 4
        radius: 2
        color: item.active ? AsirTheme.accent : AsirTheme.textSecondary
        Behavior on width { NumberAnimation { duration: AsirTheme.durationNormal; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function (event) {
            if (event.button === Qt.MiddleButton)
                item.newInstance();
            else if (event.button === Qt.RightButton)
                menu.popup();
            else
                item.activated();
        }
    }

    ToolTip {
        popupType: Popup.Window
        visible: mouse.containsMouse && item.label !== "" && !menu.visible
        delay: 400
        text: item.label
        padding: 0
        contentItem: Text {
            text: item.label
            leftPadding: 10; rightPadding: 10; topPadding: 5; bottomPadding: 5
            font.family: AsirTheme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
            color: AsirTheme.textPrimary
        }
        background: Rectangle {
            radius: AsirTheme.radiusSm
            color: AsirTheme.surfaceElevated
            border.width: 1
            border.color: AsirTheme.glassBorderSubtle
        }
    }

    Menu {
        id: menu
        popupType: Popup.Window
        MenuItem { text: item.label; enabled: false }
        MenuSeparator {}
        MenuItem { text: item.running ? "Open new window" : "Open"; onTriggered: item.running ? item.newInstance() : item.activated() }
        MenuItem { text: "Close window"; visible: item.canClose; height: visible ? implicitHeight : 0; onTriggered: item.closeRequested() }
    }
}
