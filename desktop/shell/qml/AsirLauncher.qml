// AsirOS 1.0 — ADE launcher: search, categories, every installed application, session buttons.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

AsirGlass {
    id: launcher
    required property var shell
    radius: 22
    strong: true

    onVisibleChanged: {
        if (visible) {
            search.text = "";
            grid.category = "";
            search.forceActiveFocus();
        }
    }

    // On Wayland, Qt starts the application only after KWin hands out an activation token for
    // this window; hiding the pop-up at once would drop the request, so close it a moment later.
    Timer {
        id: closeAfterLaunch
        interval: 350
        onTriggered: launcher.shell.closePopups()
    }

    // Swallow clicks on the panel itself so they do not close the pop-up.
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 16

        // Search
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            radius: 14
            color: AsirTheme.glassFillSubtle
            border.width: 1
            border.color: search.activeFocus ? AsirTheme.accent : AsirTheme.glassBorderSubtle

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 10
                Kirigami.Icon {
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
                    isMask: true
                    color: AsirTheme.textMuted
                    source: "search-symbolic"
                    fallback: "edit-find"
                }
                TextField {
                    id: search
                    Layout.fillWidth: true
                    placeholderText: "Search applications, settings, and files"
                    placeholderTextColor: AsirTheme.textMuted
                    color: AsirTheme.textPrimary
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 15
                    background: null
                    Keys.onReturnPressed: grid.launchFirst()
                    Keys.onEnterPressed: grid.launchFirst()
                    Keys.onEscapePressed: launcher.shell.closePopups()
                }
            }
        }

        // Categories
        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: search.text === ""
            Repeater {
                model: [
                    { key: "", label: "All" },
                    { key: "Internet", label: "Internet" },
                    { key: "Office", label: "Office" },
                    { key: "Graphics", label: "Graphics" },
                    { key: "Multimedia", label: "Multimedia" },
                    { key: "Development", label: "Development" },
                    { key: "System", label: "System" },
                    { key: "Utilities", label: "Utilities" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool selected: grid.category === modelData.key
                    height: 28
                    width: chipText.implicitWidth + 24
                    radius: 14
                    color: selected ? AsirTheme.accent : chipArea.containsMouse ? AsirTheme.glassFillSubtle : "transparent"
                    border.width: selected ? 0 : 1
                    border.color: AsirTheme.glassBorderSubtle
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: modelData.label
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: parent.selected ? AsirTheme.textOnAccent : AsirTheme.textSecondary
                    }
                    MouseArea {
                        id: chipArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: grid.category = modelData.key
                    }
                }
            }
        }

        // Every installed application; follows installs and removals live.
        AsirAppGrid {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            query: search.text.toLowerCase()
            onLaunched: function (appId) {
                if (appId === "asiros-about.desktop") {
                    launcher.shell.openSettings("about");
                }
                closeAfterLaunch.restart();
            }
        }

        // Asir Spotlight Calculator: safe arithmetic evaluation with one-click copy
        Rectangle {
            id: calcCard
            readonly property string expr: search.text.trim()
            readonly property string result: {
                if (!/^[0-9\s.+\-*/()%]+$/.test(expr) || !/[+\-*/%]/.test(expr))
                    return "";
                try {
                    var v = Function("\"use strict\"; return (" + expr + ");")();
                    if (typeof v === "number" && isFinite(v))
                        return String(Math.round(v * 1000000) / 1000000);
                } catch (e) {}
                return "";
            }
            visible: result !== ""
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            radius: 12
            color: AsirTheme.accentSoft
            border.width: 1
            border.color: AsirTheme.accent
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                Text {
                    text: calcCard.expr + "  =  " + calcCard.result
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                    Layout.fillWidth: true
                }
                AsirButton {
                    text: "Copy"
                    primary: true
                    onClicked: {
                        if (launcher.shell.desk) launcher.shell.desk.copyText(calcCard.result);
                        closeAfterLaunch.restart();
                    }
                }
            }
        }

        // Universal search: matching Settings pages
        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: search.text.trim().length >= 2 && settingsRepeater.count > 0
            Repeater {
                id: settingsRepeater
                readonly property var allPages: [
                    { id: "appearance", label: "Settings: Appearance", keys: "appearance theme dark light accent blur" },
                    { id: "desktop",    label: "Settings: Desktop",    keys: "desktop widgets workspaces welcome" },
                    { id: "display",    label: "Settings: Display",    keys: "display monitor scale hidpi screen" },
                    { id: "input",      label: "Settings: Input",      keys: "input touchpad gesture mouse" },
                    { id: "clipboard",  label: "Settings: Clipboard",  keys: "clipboard history copy paste" },
                    { id: "network",    label: "Settings: Network Admin Center", keys: "network wifi ip static dhcp dns gateway ethernet interface" },
                    { id: "bluetooth",  label: "Settings: Smart Bluetooth",      keys: "bluetooth bt pair wireless headphones speaker" },
                    { id: "sound",      label: "Settings: Sound",                keys: "sound audio volume mute pipewire" },
                    { id: "power",      label: "Settings: Power",                keys: "power battery profile performance" },
                    { id: "security",   label: "Settings: Security & UFW Firewall", keys: "security firewall ufw port rule apparmor luks" },
                    { id: "about",      label: "Settings: About",      keys: "about system version kernel" }
                ]
                model: {
                    var q = search.text.trim().toLowerCase();
                    if (q.length < 2) return [];
                    return allPages.filter(function (p) { return p.keys.indexOf(q) !== -1; });
                }
                delegate: AsirButton {
                    required property var modelData
                    text: modelData.label
                    onClicked: launcher.shell.openSettings(modelData.id)
                }
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(140, contentHeight)
            visible: search.text.trim().length >= 2 && fileHits.length > 0
            clip: true
            spacing: 4
            model: fileHits
            property var fileHits: []
            function refresh() {
                fileHits = launcher.shell.desk ? launcher.shell.desk.searchFiles(search.text) : [];
            }
            Connections {
                target: search
                function onTextChanged() { fileTimer.restart(); }
            }
            Timer {
                id: fileTimer
                interval: 180
                onTriggered: parent.refresh()
            }
            delegate: ItemDelegate {
                required property string modelData
                width: ListView.view.width
                text: modelData
                font.family: AsirTheme.fontFamily
                onClicked: {
                    Qt.openUrlExternally("asiros-system:open/" + modelData);
                    closeAfterLaunch.restart();
                }
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AsirTheme.glassBorderSubtle }

        // User and session
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                gradient: Gradient {
                    GradientStop { position: 0.0; color: AsirTheme.accentHover }
                    GradientStop { position: 1.0; color: AsirTheme.accent }
                }
                Text {
                    anchors.centerIn: parent
                    text: launcher.shell.sys.userName.charAt(0).toUpperCase()
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    color: AsirTheme.textOnAccent
                }
            }
            ColumnLayout {
                spacing: 0
                Text {
                    text: launcher.shell.sys.userName
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: launcher.shell.sys.hostname + "  ·  " + launcher.shell.sys.osName
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 11
                    color: AsirTheme.textMuted
                }
            }
            Item { Layout.fillWidth: true }
            AsirSessionButtons { shell: launcher.shell }
        }
    }
}
