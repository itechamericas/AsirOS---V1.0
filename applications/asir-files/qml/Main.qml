import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 1120
    height: 680
    minimumWidth: 780
    minimumHeight: 480
    title: "Asir Files — AsirOS Fusion"
    color: AsirTheme.canvas

    property bool gridView: false
    property bool showPreview: true
    property var tabs: [files.path]
    property int activeTab: 0

    function openInActiveTab(targetPath) {
        files.open(targetPath);
        var next = tabs.slice();
        next[activeTab] = files.path;
        tabs = next;
    }

    function addTab() {
        var next = tabs.slice();
        next.push(files.path);
        tabs = next;
        activeTab = next.length - 1;
    }

    function closeTab(idx) {
        if (tabs.length <= 1) return;
        var next = tabs.slice();
        next.splice(idx, 1);
        tabs = next;
        activeTab = Math.min(activeTab, next.length - 1);
        files.open(tabs[activeTab]);
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceMd
        spacing: AsirTheme.spaceSm
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        // Browser-style multi-tab bar
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: win.tabs
                delegate: Rectangle {
                    required property int index
                    required property string modelData
                    readonly property bool active: index === win.activeTab
                    readonly property string tabTitle: modelData === "/" ? "/" : modelData.split("/").pop()
                    implicitHeight: 32
                    implicitWidth: Math.min(200, tabRow.implicitWidth + 18)
                    radius: AsirTheme.radiusMd
                    color: active ? AsirTheme.surfaceElevated : AsirTheme.surface
                    border.width: 1
                    border.color: active ? AsirTheme.accent : AsirTheme.borderSubtle

                    RowLayout {
                        id: tabRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: tabTitle || "Home"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: AsirTheme.fontCaption
                            font.weight: active ? Font.DemiBold : Font.Normal
                            color: AsirTheme.textPrimary
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: win.tabs.length > 1
                            text: "×"
                            font.pixelSize: 13
                            color: AsirTheme.textMuted
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.closeTab(index)
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            win.activeTab = index;
                            files.open(win.tabs[index]);
                        }
                    }
                }
            }

            AsirButton {
                text: "+ Tab"
                implicitWidth: 64
                implicitHeight: 32
                leftPadding: 8; rightPadding: 8
                onClicked: win.addTab()
            }

            Item { Layout.fillWidth: true }

            AsirButton {
                text: win.gridView ? "List View" : "Grid View"
                implicitHeight: 32
                onClicked: win.gridView = !win.gridView
            }
            AsirButton {
                text: win.showPreview ? "Hide Inspector" : "Show Inspector"
                implicitHeight: 32
                onClicked: win.showPreview = !win.showPreview
            }
        }

        // Explorer-style navigation toolbar: Up, Home, clickable Breadcrumbs, Search
        RowLayout {
            Layout.fillWidth: true
            spacing: AsirTheme.spaceSm

            AsirButton { text: "↑ Up"; implicitWidth: 72; onClicked: { files.up(); win.openInActiveTab(files.path); } }
            AsirButton { text: "⌂ Home"; implicitWidth: 84; onClicked: { files.home(); win.openInActiveTab(files.path); } }

            // Clickable breadcrumbs bar
            AsirSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: AsirTheme.minControlHeight
                radius: AsirTheme.radiusMd

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 6
                    contentWidth: crumbRow.implicitWidth
                    clip: true

                    Row {
                        id: crumbRow
                        spacing: 4
                        anchors.verticalCenter: parent.verticalCenter

                        Repeater {
                            model: {
                                var parts = files.path.split("/").filter(function (s) { return s.length > 0; });
                                var out = [{ label: "/", full: "/" }];
                                var acc = "";
                                for (var i = 0; i < parts.length; ++i) {
                                    acc += "/" + parts[i];
                                    out.push({ label: parts[i], full: acc });
                                }
                                return out;
                            }
                            delegate: Row {
                                required property var modelData
                                required property int index
                                spacing: 4
                                Text {
                                    visible: index > 0
                                    text: "›"
                                    color: AsirTheme.textMuted
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Rectangle {
                                    implicitWidth: crumbTxt.implicitWidth + 12
                                    implicitHeight: 24
                                    radius: 6
                                    color: crumbArea.containsMouse ? AsirTheme.surfaceHover : "transparent"
                                    Text {
                                        id: crumbTxt
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        font.family: AsirTheme.fontFamily
                                        font.pixelSize: AsirTheme.fontCaption
                                        color: AsirTheme.textPrimary
                                    }
                                    MouseArea {
                                        id: crumbArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.openInActiveTab(modelData.full)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            AsirSearchField {
                Layout.preferredWidth: 230
                placeholderText: "Filter current folder..."
                onTextChanged: files.filterQuery = text
            }
        }

        // Action ribbon
        RowLayout {
            Layout.fillWidth: true
            spacing: AsirTheme.spaceSm

            TextField {
                id: nameInput
                Layout.fillWidth: true
                placeholderText: "Enter folder name or new name for selected item"
                font.family: AsirTheme.fontFamily
                color: AsirTheme.textPrimary
                onAccepted: { files.mkdir(text); text = ""; }
            }
            AsirButton { text: "New Folder"; primary: true; onClicked: { files.mkdir(nameInput.text); nameInput.text = ""; } }
            AsirButton { text: "Rename"; enabled: files.selectedPath.length > 0; onClicked: { files.renameSelected(nameInput.text); nameInput.text = ""; } }
            AsirButton { text: "Duplicate"; enabled: files.selectedPath.length > 0; onClicked: files.copySelected() }
            AsirButton { text: "Archive (.tar.gz)"; enabled: files.selectedPath.length > 0; onClicked: files.archiveSelected() }
            AsirButton { text: "Trash"; enabled: files.selectedPath.length > 0; onClicked: files.trashSelected() }
            AsirButton { text: files.showHidden ? "Hide Hidden" : "Show Hidden"; onClicked: files.showHidden = !files.showHidden }
        }

        // Main 3-pane Fusion Explorer: Sidebar | File List/Grid | Preview & Permissions Inspector
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: AsirTheme.spaceSm

            // Left sidebar: Favorites & Mounted/Removable Drives
            AsirSurface {
                Layout.preferredWidth: 210
                Layout.fillHeight: true
                radius: AsirTheme.radiusLg

                Flickable {
                    anchors.fill: parent
                    anchors.margins: AsirTheme.spaceSm
                    contentHeight: sideCol.implicitHeight
                    clip: true

                    ColumnLayout {
                        id: sideCol
                        width: parent.width
                        spacing: 4

                        Text {
                            text: "FAVORITES"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: AsirTheme.textMuted
                            Layout.leftMargin: 8
                            Layout.topMargin: 4
                        }

                        Repeater {
                            model: files.favorites
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                radius: AsirTheme.radiusSm
                                color: files.path === modelData.path ? AsirTheme.accentSoft
                                     : favArea.containsMouse ? AsirTheme.surfaceHover : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8
                                    Text { text: modelData.icon; color: AsirTheme.accent; font.pixelSize: 14 }
                                    Text {
                                        text: modelData.label
                                        font.family: AsirTheme.fontFamily
                                        font.pixelSize: AsirTheme.fontBody
                                        color: AsirTheme.textPrimary
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                                MouseArea {
                                    id: favArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.openInActiveTab(modelData.path)
                                }
                            }
                        }

                        Text {
                            text: "STORAGE & VOLUMES"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: AsirTheme.textMuted
                            Layout.leftMargin: 8
                            Layout.topMargin: 12
                        }

                        Repeater {
                            model: files.volumes
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                radius: AsirTheme.radiusSm
                                color: volArea.containsMouse ? AsirTheme.surfaceHover : "transparent"

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 8
                                    spacing: 0
                                    Text {
                                        text: "⛁ " + modelData.label
                                        font.family: AsirTheme.fontFamily
                                        font.pixelSize: 12
                                        color: AsirTheme.textPrimary
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: modelData.free + " free"
                                        font.family: AsirTheme.fontMono
                                        font.pixelSize: 10
                                        color: AsirTheme.textMuted
                                    }
                                }
                                MouseArea {
                                    id: volArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.openInActiveTab(modelData.path)
                                }
                            }
                        }
                    }
                }
            }

            // Center pane: List view or Grid view + Empty State
            AsirSurface {
                Layout.fillWidth: true
                Layout.fillHeight: true
                elevated: true
                radius: AsirTheme.radiusLg

                AsirEmptyState {
                    anchors.centerIn: parent
                    width: parent.width - 32
                    visible: files.entries.length === 0
                    iconText: "▤"
                    title: "This folder is empty"
                    subtitle: files.filterQuery.length > 0 ? "No items match your filter." : "Create a new folder or navigate using the sidebar."
                }

                ListView {
                    id: listing
                    visible: !win.gridView && files.entries.length > 0
                    anchors.fill: parent
                    anchors.margins: AsirTheme.spaceSm
                    clip: true
                    model: files.entries
                    delegate: ItemDelegate {
                        required property string name
                        required property string path
                        required property bool dir
                        required property string size
                        required property string permissions
                        required property string modified
                        width: listing.width
                        highlighted: files.selectedPath === path
                        contentItem: RowLayout {
                            spacing: 12
                            Text {
                                text: (dir ? "▸  " : "    ") + name
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: AsirTheme.fontBody
                                color: AsirTheme.textPrimary
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            Text {
                                text: permissions
                                font.family: AsirTheme.fontMono
                                font.pixelSize: 11
                                color: AsirTheme.textMuted
                                Layout.preferredWidth: 82
                            }
                            Text {
                                text: modified
                                font.family: AsirTheme.fontMono
                                font.pixelSize: 11
                                color: AsirTheme.textMuted
                                Layout.preferredWidth: 118
                            }
                            Text {
                                text: size
                                font.family: AsirTheme.fontMono
                                font.pixelSize: 11
                                color: AsirTheme.textSecondary
                                Layout.preferredWidth: 74
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                        onClicked: files.selectedPath = path
                        onDoubleClicked: { files.activate(path, dir); if (dir) win.openInActiveTab(files.path); }
                    }
                }

                GridView {
                    id: gridListing
                    visible: win.gridView && files.entries.length > 0
                    anchors.fill: parent
                    anchors.margins: AsirTheme.spaceMd
                    clip: true
                    cellWidth: 132
                    cellHeight: 112
                    model: files.entries
                    delegate: Rectangle {
                        required property string name
                        required property string path
                        required property bool dir
                        required property string size
                        width: gridListing.cellWidth - 8
                        height: gridListing.cellHeight - 8
                        radius: AsirTheme.radiusMd
                        color: files.selectedPath === path ? AsirTheme.accentSoft : AsirTheme.surface
                        border.width: 1
                        border.color: files.selectedPath === path ? AsirTheme.accent : AsirTheme.borderSubtle

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 4
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: dir ? "📁" : "📄"
                                font.pixelSize: 28
                            }
                            Text {
                                Layout.fillWidth: true
                                text: name
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: 12
                                color: AsirTheme.textPrimary
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: size
                                font.family: AsirTheme.fontMono
                                font.pixelSize: 10
                                color: AsirTheme.textMuted
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: files.selectedPath = path
                            onDoubleClicked: { files.activate(path, dir); if (dir) win.openInActiveTab(files.path); }
                        }
                    }
                }
            }

            // Right inspector: File Preview & Permissions
            AsirSurface {
                visible: win.showPreview
                Layout.preferredWidth: 250
                Layout.fillHeight: true
                radius: AsirTheme.radiusLg

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AsirTheme.spaceMd
                    spacing: AsirTheme.spaceSm

                    Text {
                        text: "INSPECTOR & PREVIEW"
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: AsirTheme.textMuted
                    }

                    Text {
                        Layout.fillWidth: true
                        text: files.selectedInfo.name || "No item selected"
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: AsirTheme.fontHeading
                        font.weight: Font.DemiBold
                        color: AsirTheme.textPrimary
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        visible: Boolean(files.selectedInfo.size)
                        text: "Size: " + (files.selectedInfo.size || "")
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: AsirTheme.fontCaption
                        color: AsirTheme.textSecondary
                    }
                    Text {
                        visible: Boolean(files.selectedInfo.permissions)
                        text: "Mode: " + (files.selectedInfo.permissions || "")
                        font.family: AsirTheme.fontMono
                        font.pixelSize: 11
                        color: AsirTheme.textSecondary
                    }
                    Text {
                        visible: Boolean(files.selectedInfo.owner)
                        text: "Owner: " + (files.selectedInfo.owner || "")
                        font.family: AsirTheme.fontMono
                        font.pixelSize: 11
                        color: AsirTheme.textSecondary
                    }
                    Text {
                        visible: Boolean(files.selectedInfo.modified)
                        text: "Modified: " + (files.selectedInfo.modified || "")
                        font.family: AsirTheme.fontMono
                        font.pixelSize: 11
                        color: AsirTheme.textMuted
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: AsirTheme.borderSubtle }

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: width
                        contentHeight: prevTxt.implicitHeight
                        Text {
                            id: prevTxt
                            width: parent.width
                            text: files.selectedInfo.preview || (files.selectedPath.length > 0 ? "Preview available for plain text files." : "Select a file to inspect permissions, metadata, and content.")
                            font.family: AsirTheme.fontMono
                            font.pixelSize: 11
                            color: AsirTheme.textMuted
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }

        // Status bar
        Text {
            text: files.path + "   ·   " + files.status
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontCaption
            color: AsirTheme.textMuted
            elide: Text.ElideMiddle
            Layout.fillWidth: true
        }
    }
}
