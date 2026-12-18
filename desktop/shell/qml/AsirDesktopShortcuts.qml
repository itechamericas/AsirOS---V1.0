// AsirOS ADE 1.0 — Fusion Desktop Shortcuts & Desktop Context Menu
// Displays real files and .desktop shortcuts from the user's XDG Desktop directory.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

Item {
    id: desktopShortcuts
    required property var shell

    property var entries: []

    function refresh() {
        entries = desktopShortcuts.shell.desk ? desktopShortcuts.shell.desk.desktopEntries() : [];
    }

    Component.onCompleted: refresh()
    Timer { interval: 10000; running: true; repeat: true; onTriggered: desktopShortcuts.refresh() }

    // Desktop background click & right-click context menu
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function (mouse) {
            desktopShortcuts.shell.closePopups();
            if (mouse.button === Qt.RightButton)
                desktopMenu.popup();
        }
    }

    // Real XDG Desktop entries grid (clean, unobtrusive, drag-and-drop friendly)
    GridView {
        id: shortcutGrid
        anchors.fill: parent
        anchors.topMargin: desktopShortcuts.shell.topBarHeight + 18
        anchors.bottomMargin: desktopShortcuts.shell.dockReserve + 18
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        flow: GridView.FlowTopToBottom
        cellWidth: AsirTheme.easyMode ? 116 : 96
        cellHeight: AsirTheme.easyMode ? 112 : 96
        clip: true
        interactive: false
        model: desktopShortcuts.entries

        delegate: Item {
            id: iconCell
            required property var modelData
            width: shortcutGrid.cellWidth
            height: shortcutGrid.cellHeight

            Rectangle {
                id: iconCard
                anchors.fill: parent
                anchors.margins: 6
                radius: AsirTheme.radiusMd
                color: cellArea.containsMouse ? AsirTheme.glassFillSubtle : "transparent"
                border.width: cellArea.containsMouse ? 1 : 0
                border.color: AsirTheme.glassBorderSubtle

                Drag.active: cellArea.drag.active
                Drag.hotSpot.x: width / 2
                Drag.hotSpot.y: height / 2

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: AsirTheme.easyMode ? 48 : 42
                        height: width
                        radius: 12
                        color: AsirTheme.glassFill
                        border.width: 1
                        border.color: AsirTheme.glassBorderSubtle

                        Text {
                            anchors.centerIn: parent
                            text: iconCell.modelData.iconGlyph || "📄"
                            font.pixelSize: AsirTheme.easyMode ? 22 : 19
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: iconCell.modelData.name || ""
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: AsirTheme.easyMode ? 13 : 11
                        font.weight: Font.Medium
                        color: "#F8FAFC"
                        style: Text.Outline
                        styleColor: "#80000000"
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    }
                }

                MouseArea {
                    id: cellArea
                    anchors.fill: parent
                    hoverEnabled: true
                    drag.target: iconCard
                    drag.threshold: 10
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onReleased: {
                        iconCard.x = 6;
                        iconCard.y = 6;
                    }
                    onDoubleClicked: {
                        if (iconCell.modelData.isShortcut && iconCell.modelData.fileName)
                            desktopShortcuts.shell.launchApp(iconCell.modelData.fileName);
                        else if (iconCell.modelData.path)
                            Qt.openUrlExternally("asiros-system:open/" + iconCell.modelData.path);
                    }
                    onClicked: function (mouse) {
                        if (mouse.button === Qt.RightButton)
                            desktopMenu.popup();
                    }
                }
            }
        }
    }

    AsirContextMenu {
        id: desktopMenu
        MenuItem {
            text: "New Folder on Desktop"
            onTriggered: {
                if (desktopShortcuts.shell.desk && desktopShortcuts.shell.desk.createDesktopFolder("New Folder"))
                    desktopShortcuts.refresh();
            }
        }
        MenuItem {
            text: "Open Terminal Here"
            onTriggered: desktopShortcuts.shell.toggleTerminal()
        }
        MenuItem {
            text: "Refresh Desktop"
            onTriggered: desktopShortcuts.refresh()
        }
        MenuSeparator {}
        MenuItem {
            text: "Asir Atmosphere (Themes & Wallpaper)"
            onTriggered: desktopShortcuts.shell.openSettings("appearance")
        }
        MenuItem {
            text: "Display & Scaling Settings"
            onTriggered: desktopShortcuts.shell.openSettings("display")
        }
        MenuItem {
            text: AsirTheme.easyMode ? "Disable Asir Easy Mode" : "Enable Asir Easy Mode"
            onTriggered: AsirTheme.easyMode = !AsirTheme.easyMode
        }
    }
}
