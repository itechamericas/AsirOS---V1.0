// AsirOS 1.0 — Asir Application Menu + Asir Intelligence universal search.
// Combines Windows Start familiarity with Ubuntu real XDG .desktop discovery.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

AsirGlass {
    id: launcher
    required property var shell
    radius: 20
    strong: true

    property var recentFilesList: []

    onVisibleChanged: {
        if (visible) {
            search.text = "";
            grid.category = "";
            recentFilesList = launcher.shell.desk ? launcher.shell.desk.recentFiles() : [];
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
        anchors.margins: 20
        spacing: 12

        // Asir Intelligence universal search bar
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: AsirTheme.easyMode ? 50 : 44
            radius: 13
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
                    color: search.activeFocus ? AsirTheme.accent : AsirTheme.textMuted
                    source: "search-symbolic"
                    fallback: "edit-find"
                }
                TextField {
                    id: search
                    Layout.fillWidth: true
                    placeholderText: "Asir Intelligence — apps, files, settings, math, or actions"
                    placeholderTextColor: AsirTheme.textMuted
                    color: AsirTheme.textPrimary
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontBody
                    background: null
                    Keys.onReturnPressed: grid.launchFirst()
                    Keys.onEnterPressed: grid.launchFirst()
                    Keys.onEscapePressed: launcher.shell.closePopups()
                }
            }
        }

        // Recently used apps strip (populated from real user launches)
        RowLayout {
            Layout.fillWidth: true
            visible: search.text === "" && launcher.shell.recentApps && launcher.shell.recentApps.length > 0
            spacing: 6
            Text {
                text: "Recent:"
                font.family: AsirTheme.fontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: AsirTheme.textMuted
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: launcher.shell.recentApps || []
                    delegate: Rectangle {
                        required property string modelData
                        readonly property string prettyName: modelData.replace(/\.desktop$/, "").replace(/^org\.(kde|gnome)\./, "")
                        height: 24
                        width: recText.implicitWidth + 16
                        radius: 12
                        color: recArea.containsMouse ? AsirTheme.accentSoft : AsirTheme.glassFillSubtle
                        border.width: 1
                        border.color: AsirTheme.glassBorderSubtle
                        Text {
                            id: recText
                            anchors.centerIn: parent
                            text: parent.prettyName
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 11
                            color: AsirTheme.textPrimary
                        }
                        MouseArea {
                            id: recArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                launcher.shell.launchApp(modelData);
                                closeAfterLaunch.restart();
                            }
                        }
                    }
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
                    { key: "", label: "All Apps" },
                    { key: "Internet", label: "Internet" },
                    { key: "Office", label: "Office" },
                    { key: "Graphics", label: "Graphics" },
                    { key: "Multimedia", label: "Media" },
                    { key: "Development", label: "Development" },
                    { key: "System", label: "System" },
                    { key: "Utilities", label: "Utilities" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool selected: grid.category === modelData.key
                    height: AsirTheme.easyMode ? 32 : 27
                    width: chipText.implicitWidth + 22
                    radius: 13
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

        // All real installed applications from standard Linux .desktop entries (never hardcoded)
        Connections {
            target: launcher.shell
            function onLauncherOpenChanged() { if (launcher.shell.launcherOpen) grid.refresh(); }
        }
        AsirAppGrid {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            query: search.text.toLowerCase()
            onLaunched: function (appId) {
                launcher.shell.recordRecentApp(appId);
                if (appId === "asiros-about.desktop") {
                    launcher.shell.openSettings("about");
                }
                closeAfterLaunch.restart();
            }
        }

        // Recently accessed user files (from real XDG Documents / Downloads / Desktop)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            visible: search.text === "" && launcher.recentFilesList.length > 0

            Text {
                text: "Recently Accessed Files"
                font.family: AsirTheme.fontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: AsirTheme.textMuted
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: launcher.recentFilesList.slice(0, 4)
                    delegate: Rectangle {
                        required property var modelData
                        height: 26
                        width: Math.min(220, rfText.implicitWidth + 20)
                        radius: 8
                        color: rfArea.containsMouse ? AsirTheme.accentSoft : AsirTheme.glassFillSubtle
                        border.width: 1
                        border.color: AsirTheme.glassBorderSubtle
                        Text {
                            id: rfText
                            anchors.centerIn: parent
                            width: parent.width - 14
                            elide: Text.ElideRight
                            text: "📄 " + modelData.name
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 11
                            color: AsirTheme.textPrimary
                        }
                        MouseArea {
                            id: rfArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Qt.openUrlExternally("asiros-system:open/" + modelData.path);
                                closeAfterLaunch.restart();
                            }
                        }
                    }
                }
            }
        }

        // Asir Intelligence inline calculator: safe arithmetic evaluation with one-click copy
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

        // Asir Intelligence quick system actions & Settings search (privacy-safe, local only)
        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: search.text.trim().length >= 2 && (actionRepeater.count > 0 || settingsRepeater.count > 0)

            Repeater {
                id: actionRepeater
                readonly property var quickActions: [
                    { id: "snap-left",  label: "Action: Snap Window Left",   keys: "snap tile split left window" },
                    { id: "snap-right", label: "Action: Snap Window Right",  keys: "snap tile split right window" },
                    { id: "easy-mode",  label: "Action: Toggle Easy Mode",   keys: "easy mode simple beginner large" },
                    { id: "cycle-theme",label: "Action: Switch Fusion Theme",keys: "theme fusion light midnight aurora graphite adaptive" },
                    { id: "lock",       label: "Action: Lock Screen",        keys: "lock screen sleep secure" }
                ]
                model: {
                    var q = search.text.trim().toLowerCase();
                    if (q.length < 2) return [];
                    return quickActions.filter(function (a) { return a.keys.indexOf(q) !== -1; });
                }
                delegate: AsirButton {
                    required property var modelData
                    text: modelData.label
                    primary: true
                    onClicked: {
                        if (modelData.id === "snap-left") launcher.shell.ubuntu.tileWindow("left");
                        else if (modelData.id === "snap-right") launcher.shell.ubuntu.tileWindow("right");
                        else if (modelData.id === "easy-mode") AsirTheme.easyMode = !AsirTheme.easyMode;
                        else if (modelData.id === "cycle-theme") AsirTheme.cycleTheme();
                        else if (modelData.id === "lock") launcher.shell.lockScreen();
                        closeAfterLaunch.restart();
                    }
                }
            }

            Repeater {
                id: settingsRepeater
                readonly property var allPages: [
                    { id: "appearance", label: "Settings: Asir Atmosphere",        keys: "appearance atmosphere theme dark light accent blur fusion wallpaper" },
                    { id: "desktop",    label: "Settings: Desktop & Taskbar",      keys: "desktop widgets workspaces taskbar dock easy mode" },
                    { id: "display",    label: "Settings: Display & Scaling",      keys: "display monitor scale hidpi screen" },
                    { id: "input",      label: "Settings: Input & Touchpad",       keys: "input touchpad gesture mouse" },
                    { id: "clipboard",  label: "Settings: Clipboard",              keys: "clipboard history copy paste" },
                    { id: "network",    label: "Settings: Network Admin Center",   keys: "network wifi ip static dhcp dns gateway ethernet interface" },
                    { id: "bluetooth",  label: "Settings: Asir Connect Bluetooth", keys: "bluetooth bt pair wireless connect phone" },
                    { id: "sound",      label: "Settings: Sound",                  keys: "sound audio volume mute pipewire" },
                    { id: "power",      label: "Settings: Power",                  keys: "power battery profile performance" },
                    { id: "security",   label: "Settings: Asir Protect Security",  keys: "security protect firewall ufw port rule apparmor luks privacy" },
                    { id: "about",      label: "Settings: About AsirOS",           keys: "about system version kernel" }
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

        // Real home file search results
        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(130, contentHeight)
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

        // User Account & Session Power Controls (Lock, Logout, Suspend, Restart, Shutdown)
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
