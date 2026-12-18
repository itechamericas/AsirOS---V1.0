// AsirOS 1.0 — Fusion Taskbar Item: adaptive sizing, Easy Mode labels, live window preview card, context menu.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

Item {
    id: item
    property string label: ""
    property string iconName: ""
    property var iconSource: null
    property bool symbolic: false
    property bool running: false
    property bool active: false
    property bool minimized: false
    property bool attention: false
    property bool canClose: false

    signal activated()
    signal newInstance()
    signal minimizeRequested()
    signal snapLeftRequested()
    signal snapRightRequested()
    signal closeRequested()

    readonly property int cellSide: AsirTheme.easyMode ? 60 : (AsirTheme.taskbarDensity === "compact" ? 42 : 48)
    Layout.preferredWidth: visible ? (AsirTheme.easyMode ? 76 : cellSide) : 0
    Layout.preferredHeight: cellSide
    implicitWidth: AsirTheme.easyMode ? 76 : cellSide
    implicitHeight: cellSide

    focus: false
    Accessible.role: Accessible.Button
    Accessible.name: item.label

    Rectangle {
        id: tile
        anchors.centerIn: parent
        anchors.verticalCenterOffset: mouse.containsMouse ? -2 : 0
        width: parent.width - 4
        height: parent.height - 4
        radius: 12
        color: item.active ? AsirTheme.accentSoft
             : mouse.containsMouse ? AsirTheme.glassFillSubtle : "transparent"
        border.width: item.active || item.attention ? 1 : 0
        border.color: item.attention ? AsirTheme.warning : AsirTheme.accent
        scale: mouse.pressed ? 0.93 : (AsirTheme.dockMagnify && mouse.containsMouse) ? 1.07 : 1.0
        Behavior on scale { NumberAnimation { duration: AsirTheme.durationFast; easing.type: Easing.OutCubic } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: AsirTheme.durationFast; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }

        Column {
            anchors.centerIn: parent
            spacing: 2

            Kirigami.Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                width: item.symbolic ? 20 : (AsirTheme.easyMode ? 28 : 28)
                height: width
                source: item.iconSource ? item.iconSource : item.iconName
                isMask: item.symbolic
                Kirigami.Theme.inherit: false
                Kirigami.Theme.textColor: AsirTheme.textPrimary
                color: AsirTheme.textPrimary
                onColorChanged: if (item.symbolic) { var s = source; source = ""; source = s; }
                fallback: "application-x-executable"
            }

            Text {
                visible: AsirTheme.easyMode && item.label.length > 0
                anchors.horizontalCenter: parent.horizontalCenter
                width: tile.width - 6
                text: item.label
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                font.family: AsirTheme.fontFamily
                font.pixelSize: 10
                font.weight: Font.Medium
                color: AsirTheme.textPrimary
            }
        }
    }

    // Running / active indicator bar
    Rectangle {
        visible: item.running
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -2
        width: item.active ? 16 : 6
        height: 3
        radius: 2
        color: item.active ? AsirTheme.accent : (item.minimized ? AsirTheme.textMuted : AsirTheme.textSecondary)
        Behavior on width { NumberAnimation { duration: AsirTheme.durationNormal; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            if (item.running) previewTimer.restart();
        }
        onExited: {
            previewTimer.stop();
            previewHideTimer.restart();
        }
        onClicked: function (event) {
            previewPopup.close();
            if (event.button === Qt.MiddleButton)
                item.newInstance();
            else if (event.button === Qt.RightButton)
                menu.popup();
            else
                item.activated();
        }
    }

    Timer {
        id: previewTimer
        interval: 340
        onTriggered: {
            if (mouse.containsMouse && item.running && !menu.visible)
                previewPopup.open();
        }
    }
    Timer {
        id: previewHideTimer
        interval: 220
        onTriggered: {
            if (!mouse.containsMouse && !previewHover.hovered)
                previewPopup.close();
        }
    }

    // Application window preview popup for running windows
    Popup {
        id: previewPopup
        popupType: Popup.Window
        x: Math.round((item.width - width) / 2)
        y: -height - 12
        width: 248
        padding: 12

        HoverHandler {
            id: previewHover
            onHoveredChanged: if (!hovered) previewHideTimer.restart()
        }

        background: Rectangle {
            radius: AsirTheme.radiusLg
            color: AsirTheme.glassFillStrong
            border.width: 1
            border.color: AsirTheme.glassBorder
        }

        contentItem: ColumnLayout {
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Kirigami.Icon {
                    Layout.preferredWidth: 20
                    Layout.preferredHeight: 20
                    source: item.iconSource ? item.iconSource : item.iconName
                    fallback: "application-x-executable"
                }
                Text {
                    Layout.fillWidth: true
                    text: item.label
                    elide: Text.ElideRight
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
                Rectangle {
                    implicitWidth: stateLbl.implicitWidth + 10
                    implicitHeight: 18
                    radius: 9
                    color: item.active ? AsirTheme.accentSoft : AsirTheme.glassFillSubtle
                    Text {
                        id: stateLbl
                        anchors.centerIn: parent
                        text: item.active ? "Active" : (item.minimized ? "Minimized" : "Open")
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 10
                        color: item.active ? AsirTheme.accent : AsirTheme.textMuted
                    }
                }
            }

            // Quick window control bar (Focus, Snap Left, Snap Right, Close)
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                AsirButton {
                    text: item.minimized ? "Restore" : "Focus"
                    Layout.fillWidth: true
                    implicitHeight: 28
                    leftPadding: 6; rightPadding: 6
                    onClicked: { previewPopup.close(); item.activated(); }
                }
                AsirButton {
                    visible: item.canClose
                    text: "◧"
                    implicitWidth: 32; implicitHeight: 28
                    leftPadding: 4; rightPadding: 4
                    ToolTip.visible: hovered
                    ToolTip.text: "Snap Left"
                    onClicked: { previewPopup.close(); item.snapLeftRequested(); }
                }
                AsirButton {
                    visible: item.canClose
                    text: "◨"
                    implicitWidth: 32; implicitHeight: 28
                    leftPadding: 4; rightPadding: 4
                    ToolTip.visible: hovered
                    ToolTip.text: "Snap Right"
                    onClicked: { previewPopup.close(); item.snapRightRequested(); }
                }
                AsirButton {
                    visible: item.canClose
                    text: "×"
                    implicitWidth: 30; implicitHeight: 28
                    leftPadding: 4; rightPadding: 4
                    ToolTip.visible: hovered
                    ToolTip.text: "Close Window"
                    onClicked: { previewPopup.close(); item.closeRequested(); }
                }
            }
        }
    }

    // Simple label tooltip when app is not running
    ToolTip {
        popupType: Popup.Window
        visible: mouse.containsMouse && !item.running && item.label !== "" && !menu.visible
        delay: 350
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
        MenuItem { text: "Snap Left"; visible: item.canClose; height: visible ? implicitHeight : 0; onTriggered: item.snapLeftRequested() }
        MenuItem { text: "Snap Right"; visible: item.canClose; height: visible ? implicitHeight : 0; onTriggered: item.snapRightRequested() }
        MenuItem { text: item.minimized ? "Restore" : "Minimize"; visible: item.canClose; height: visible ? implicitHeight : 0; onTriggered: item.minimizeRequested() }
        MenuItem { text: "Close window"; visible: item.canClose; height: visible ? implicitHeight : 0; onTriggered: item.closeRequested() }
    }
}
