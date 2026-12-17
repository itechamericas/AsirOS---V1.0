import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0
import AsirOS 1.0

Window {
    id: shellWindow
    visible: true
    visibility: Window.FullScreen
    flags: Qt.FramelessWindowHint | Qt.Window
    width: Screen.width > 0 ? Screen.width : 1280
    height: Screen.height > 0 ? Screen.height : 800
    title: "AsirOS 1.0 — Dawn"
    color: AsirTheme.canvas

    // Live Ubuntu session facts (real /proc, /sys and network data).
    SystemStatus {
        id: sys
    }

    // Real login shell (bash) on a pseudo-terminal, shared with the Terminal window.
    TerminalSession {
        id: term
    }

    property int currentDesktop: 1
    property bool launcherOpen: false
    property bool quickSettingsOpen: false
    property bool calendarOpen: false
    property bool settingsOpen: false
    property bool welcomeOpen: false
    property bool securityOpen: false
    property bool terminalOpen: false
    property string clockTime: Qt.formatTime(new Date(), "HH:mm")
    property string clockFull: Qt.formatDateTime(new Date(), "ddd, MMM d  •  HH:mm")
    property string dateFull: Qt.formatDate(new Date(), "dddd, MMMM d, yyyy")

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            var now = new Date();
            shellWindow.clockTime = Qt.formatTime(now, "HH:mm");
            shellWindow.clockFull = Qt.formatDateTime(now, "ddd, MMM d  •  HH:mm");
            shellWindow.dateFull = Qt.formatDate(now, "dddd, MMMM d, yyyy");
        }
    }

    // Launch an installed application through its freedesktop .desktop entry.
    function launchDesktop(entryName) {
        Qt.openUrlExternally("file:///usr/share/applications/" + entryName);
    }

    function toggleTerminal() {
        shellWindow.closePopovers();
        shellWindow.terminalOpen = !shellWindow.terminalOpen;
    }

    function closePopovers() {
        launcherOpen = false;
        quickSettingsOpen = false;
        calendarOpen = false;
    }

    Item {
        id: rootCanvas
        anchors.fill: parent
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        // 1. Aurora / Dawn Mesh Wallpaper
        AsirWallpaper {
            id: wallpaper
            anchors.fill: parent
        }

        // Click desktop background to dismiss open popovers
        MouseArea {
            anchors.fill: parent
            onClicked: shellWindow.closePopovers()
        }

        // 2. Floating Glass Top Panel (KDE Plasma 6 style)
        AsirGlass {
            id: topPanel
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 10
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            height: 42
            radius: 14
            backdropSource: wallpaper
            backdropRoot: rootCanvas
            z: 50

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 10

                // Application Launcher Button
                Rectangle {
                    id: startPill
                    Layout.preferredHeight: 30
                    Layout.preferredWidth: startRow.implicitWidth + 20
                    radius: 10
                    color: shellWindow.launcherOpen ? AsirTheme.accentSoft
                         : startArea.containsMouse ? AsirTheme.glassFillSubtle
                         : "transparent"
                    border.width: shellWindow.launcherOpen ? 1 : 0
                    border.color: AsirTheme.accent

                    RowLayout {
                        id: startRow
                        anchors.centerIn: parent
                        spacing: 7

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: AsirTheme.accentHover }
                                GradientStop { position: 1.0; color: AsirTheme.accent }
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 6
                                height: 6
                                radius: 3
                                color: "#FFFFFF"
                            }
                        }

                        Text {
                            text: "AsirOS"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: AsirTheme.textPrimary
                        }
                    }

                    MouseArea {
                        id: startArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var next = !shellWindow.launcherOpen;
                            shellWindow.closePopovers();
                            shellWindow.launcherOpen = next;
                        }
                    }
                }

                Rectangle {
                    width: 1
                    height: 18
                    color: AsirTheme.glassBorderSubtle
                }

                // Workspace pager (visual only; virtual desktops are not implemented yet)
                Row {
                    spacing: 5
                    Repeater {
                        model: 4
                        delegate: Rectangle {
                            required property int index
                            property int deskNum: index + 1
                            property bool active: shellWindow.currentDesktop === deskNum
                            width: active ? 28 : 18
                            height: 22
                            radius: 8
                            color: active ? AsirTheme.accent : AsirTheme.glassFillSubtle
                            border.width: active ? 0 : 1
                            border.color: AsirTheme.glassBorderSubtle

                            Behavior on width {
                                NumberAnimation { duration: AsirTheme.durationFast; easing.type: Easing.OutCubic }
                            }
                            Behavior on color {
                                ColorAnimation { duration: AsirTheme.durationFast }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: deskNum
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: 11
                                font.weight: active ? Font.Bold : Font.Medium
                                color: active ? "#FFFFFF" : AsirTheme.textSecondary
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: shellWindow.currentDesktop = deskNum
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Clock pill: opens the calendar popover
                Rectangle {
                    Layout.preferredHeight: 30
                    Layout.preferredWidth: clockLabel.implicitWidth + 24
                    radius: 10
                    color: shellWindow.calendarOpen ? AsirTheme.accentSoft
                         : clockArea.containsMouse ? AsirTheme.glassFillSubtle
                         : "transparent"
                    border.width: shellWindow.calendarOpen ? 1 : 0
                    border.color: AsirTheme.accent

                    Text {
                        id: clockLabel
                        anchors.centerIn: parent
                        text: shellWindow.clockFull
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: AsirTheme.textPrimary
                    }

                    MouseArea {
                        id: clockArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var next = !shellWindow.calendarOpen;
                            shellWindow.closePopovers();
                            shellWindow.calendarOpen = next;
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Light / Dark toggle
                Rectangle {
                    Layout.preferredHeight: 30
                    Layout.preferredWidth: themeToggleRow.implicitWidth + 18
                    radius: 10
                    color: themeToggleArea.containsMouse ? AsirTheme.glassFillSubtle : "transparent"

                    Row {
                        id: themeToggleRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            text: AsirTheme.darkMode ? "☀" : "☾"
                            font.pixelSize: 13
                            color: AsirTheme.accent
                        }
                        Text {
                            text: AsirTheme.darkMode ? "Light" : "Dark"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: AsirTheme.textPrimary
                        }
                    }

                    MouseArea {
                        id: themeToggleArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: AsirTheme.darkMode = !AsirTheme.darkMode
                    }
                }

                // Live status + Quick Settings trigger
                Rectangle {
                    Layout.preferredHeight: 30
                    Layout.preferredWidth: trayRow.implicitWidth + 20
                    radius: 10
                    color: shellWindow.quickSettingsOpen ? AsirTheme.accentSoft
                         : trayArea.containsMouse ? AsirTheme.glassFillSubtle
                         : "transparent"
                    border.width: shellWindow.quickSettingsOpen ? 1 : 0
                    border.color: AsirTheme.accent

                    Row {
                        id: trayRow
                        anchors.centerIn: parent
                        spacing: 10

                        Row {
                            spacing: 4
                            Rectangle {
                                width: 8; height: 8; radius: 4
                                anchors.verticalCenter: parent.verticalCenter
                                color: sys.apparmorEnabled ? AsirTheme.success : AsirTheme.warning
                            }
                            Text {
                                text: sys.apparmorEnabled ? "AppArmor" : "AppArmor off"
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: 12
                                color: AsirTheme.textSecondary
                            }
                        }

                        Text {
                            text: sys.ipAddress
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 12
                            color: AsirTheme.textPrimary
                        }

                        Text {
                            text: "⚙"
                            font.pixelSize: 13
                            color: AsirTheme.textPrimary
                        }
                    }

                    MouseArea {
                        id: trayArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var next = !shellWindow.quickSettingsOpen;
                            shellWindow.closePopovers();
                            shellWindow.quickSettingsOpen = next;
                        }
                    }
                }
            }
        }

        // 3. Desktop widgets (live hero card + live system telemetry)
        ColumnLayout {
            anchors.left: parent.left
            anchors.top: topPanel.bottom
            anchors.leftMargin: 36
            anchors.topMargin: 34
            spacing: 18
            z: 5

            AsirGlass {
                Layout.preferredWidth: 380
                Layout.preferredHeight: heroCol.implicitHeight + 44
                radius: AsirTheme.radiusXl
                backdropSource: wallpaper
                backdropRoot: rootCanvas

                ColumnLayout {
                    id: heroCol
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: shellWindow.clockTime
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 52
                            font.weight: Font.Light
                            color: AsirTheme.textPrimary
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: 44; height: 44; radius: 14
                            color: AsirTheme.accentSoft
                            border.width: 1
                            border.color: AsirTheme.accent
                            Text {
                                anchors.centerIn: parent
                                text: "A"
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: 22
                                font.weight: Font.Bold
                                color: AsirTheme.accent
                            }
                        }
                    }

                    Text {
                        text: shellWindow.dateFull
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        color: AsirTheme.textSecondary
                    }

                    Text {
                        text: sys.osName + "  •  " + sys.userName + "@" + sys.hostname
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 12
                        color: AsirTheme.textMuted
                    }

                    Flow {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 8

                        Repeater {
                            model: [
                                "Kernel " + sys.kernelVersion,
                                "Session: " + sys.sessionType,
                                sys.apparmorEnabled ? "AppArmor on" : "AppArmor off"
                            ]
                            delegate: Rectangle {
                                required property string modelData
                                height: 24
                                width: chipLbl.implicitWidth + 18
                                radius: 12
                                color: AsirTheme.glassFillSubtle
                                border.width: 1
                                border.color: AsirTheme.glassBorderSubtle

                                Text {
                                    id: chipLbl
                                    anchors.centerIn: parent
                                    text: modelData
                                    font.family: AsirTheme.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: AsirTheme.textSecondary
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        spacing: 10

                        AsirButton {
                            text: "Open Terminal"
                            primary: true
                            implicitHeight: 36
                            onClicked: shellWindow.toggleTerminal()
                        }

                        AsirButton {
                            text: "Appearance"
                            implicitHeight: 36
                            onClicked: shellWindow.settingsOpen = true
                        }
                    }
                }
            }

            // Live telemetry widget
            AsirGlass {
                Layout.preferredWidth: 380
                Layout.preferredHeight: sysCol.implicitHeight + 36
                radius: AsirTheme.radiusXl
                subtle: true
                backdropSource: wallpaper
                backdropRoot: rootCanvas

                ColumnLayout {
                    id: sysCol
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "System"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: AsirTheme.textPrimary
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "Up " + sys.uptime
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: AsirTheme.success
                        }
                    }

                    // CPU
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "CPU"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                            Item { Layout.fillWidth: true }
                            Text { text: Math.round(sys.cpuPercent) + "%"; font.family: AsirTheme.fontFamily; font.pixelSize: 11; color: AsirTheme.textMuted }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            height: 5
                            radius: 3
                            color: AsirTheme.glassBorderSubtle
                            Rectangle {
                                width: parent.width * Math.min(1, sys.cpuPercent / 100)
                                height: parent.height
                                radius: 3
                                color: AsirTheme.accent
                            }
                        }
                    }

                    // Memory
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Memory"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                            Item { Layout.fillWidth: true }
                            Text { text: sys.memoryText; font.family: AsirTheme.fontFamily; font.pixelSize: 11; color: AsirTheme.textMuted }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            height: 5
                            radius: 3
                            color: AsirTheme.glassBorderSubtle
                            Rectangle {
                                width: parent.width * Math.min(1, sys.memoryPercent / 100)
                                height: parent.height
                                radius: 3
                                color: AsirTheme.accentHover
                            }
                        }
                    }

                    // Load + network
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Load " + sys.loadAverage; font.family: AsirTheme.fontFamily; font.pixelSize: 11; color: AsirTheme.textMuted }
                        Item { Layout.fillWidth: true }
                        Text { text: "IP " + sys.ipAddress; font.family: AsirTheme.fontFamily; font.pixelSize: 11; color: AsirTheme.textMuted }
                    }
                }
            }
        }

        // 4. Floating Glass Dock (bottom center)
        AsirGlass {
            id: floatingDock
            height: 66
            width: Math.min(parent.width - 40, dockRow.implicitWidth + 32)
            radius: 22
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            anchors.horizontalCenter: parent.horizontalCenter
            backdropSource: wallpaper
            backdropRoot: rootCanvas
            z: 50

            RowLayout {
                id: dockRow
                anchors.centerIn: parent
                spacing: 10

                Repeater {
                    model: [
                        { id: "launcher", name: "Launcher", glyph: "❖", tint: "#3B82F6", active: shellWindow.launcherOpen },
                        { id: "welcome",  name: "Welcome",  glyph: "✦", tint: "#8B5CF6", active: shellWindow.welcomeOpen },
                        { id: "terminal", name: "Terminal", glyph: "⌨", tint: "#22C55E", active: shellWindow.terminalOpen },
                        { id: "files",    name: "Files",    glyph: "▤", tint: "#F97316", active: false },
                        { id: "settings", name: "Settings", glyph: "⚙", tint: "#06B6D4", active: shellWindow.settingsOpen },
                        { id: "security", name: "Security", glyph: "🛡", tint: "#10B981", active: shellWindow.securityOpen },
                        { id: "theme",    name: AsirTheme.darkMode ? "Light" : "Dark", glyph: AsirTheme.darkMode ? "☀" : "☾", tint: "#F59E0B", active: false }
                    ]
                    delegate: Item {
                        id: dockItem
                        required property var modelData
                        implicitWidth: 54
                        implicitHeight: 52

                        // Hover tooltip pill above dock
                        Rectangle {
                            visible: itemMouse.containsMouse
                            anchors.bottom: parent.top
                            anchors.bottomMargin: 14
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 26
                            width: tipText.implicitWidth + 20
                            radius: 8
                            color: AsirTheme.glassFillStrong
                            border.width: 1
                            border.color: AsirTheme.glassBorder

                            Text {
                                id: tipText
                                anchors.centerIn: parent
                                text: dockItem.modelData.name
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: AsirTheme.textPrimary
                            }
                        }

                        // Squircle glass icon tile
                        Rectangle {
                            id: iconTile
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: itemMouse.containsMouse ? -5 : -2
                            width: 44
                            height: 44
                            radius: 14
                            color: itemMouse.containsMouse
                                   ? Qt.rgba(Qt.color(dockItem.modelData.tint).r, Qt.color(dockItem.modelData.tint).g, Qt.color(dockItem.modelData.tint).b, 0.36)
                                   : AsirTheme.glassFillSubtle
                            border.width: 1
                            border.color: itemMouse.containsMouse || dockItem.modelData.active
                                          ? dockItem.modelData.tint
                                          : AsirTheme.glassBorder

                            scale: itemMouse.pressed ? 0.94 : (itemMouse.containsMouse ? 1.10 : 1.0)

                            Behavior on scale {
                                NumberAnimation { duration: AsirTheme.durationFast; easing.type: Easing.OutBack }
                            }
                            Behavior on anchors.verticalCenterOffset {
                                NumberAnimation { duration: AsirTheme.durationFast; easing.type: Easing.OutCubic }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: dockItem.modelData.glyph
                                font.pixelSize: 20
                                color: AsirTheme.textPrimary
                            }
                        }

                        // Active indicator dot
                        Rectangle {
                            visible: dockItem.modelData.active
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 14
                            height: 3
                            radius: 2
                            color: AsirTheme.accent
                        }

                        MouseArea {
                            id: itemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (dockItem.modelData.id === "launcher") {
                                    var next = !shellWindow.launcherOpen;
                                    shellWindow.closePopovers();
                                    shellWindow.launcherOpen = next;
                                } else if (dockItem.modelData.id === "settings") {
                                    shellWindow.settingsOpen = !shellWindow.settingsOpen;
                                } else if (dockItem.modelData.id === "welcome") {
                                    shellWindow.welcomeOpen = !shellWindow.welcomeOpen;
                                } else if (dockItem.modelData.id === "terminal") {
                                    shellWindow.toggleTerminal();
                                } else if (dockItem.modelData.id === "files") {
                                    shellWindow.launchDesktop("org.kde.dolphin.desktop");
                                } else if (dockItem.modelData.id === "security") {
                                    shellWindow.securityOpen = !shellWindow.securityOpen;
                                } else if (dockItem.modelData.id === "theme") {
                                    AsirTheme.darkMode = !AsirTheme.darkMode;
                                }
                            }
                        }
                    }
                }
            }
        }

        // 5. Kickoff-style Launcher popover
        AsirGlass {
            id: launcherPopover
            visible: shellWindow.launcherOpen
            anchors.top: topPanel.bottom
            anchors.left: parent.left
            anchors.topMargin: 10
            anchors.leftMargin: 14
            width: 440
            height: 500
            radius: 20
            strong: true
            backdropSource: wallpaper
            backdropRoot: rootCanvas
            z: 80

            property string searchQuery: ""

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14

                TextField {
                    id: launcherSearch
                    Layout.fillWidth: true
                    placeholderText: "Search applications & settings..."
                    color: AsirTheme.textPrimary
                    placeholderTextColor: AsirTheme.textMuted
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 13
                    onTextChanged: launcherPopover.searchQuery = text.toLowerCase()
                    background: Rectangle {
                        radius: 10
                        color: AsirTheme.glassFillSubtle
                        border.width: 1
                        border.color: launcherSearch.activeFocus ? AsirTheme.accent : AsirTheme.glassBorderSubtle
                    }
                }

                Text {
                    text: "Applications & Settings"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: AsirTheme.textMuted
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 3
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        model: [
                            { id: "terminal", title: "Terminal",     sub: "Ubuntu shell (bash)", glyph: "⌨" },
                            { id: "files",    title: "Files",        sub: "Dolphin",             glyph: "▤" },
                            { id: "welcome",  title: "Asir Welcome", sub: "Getting Started",     glyph: "✦" },
                            { id: "settings", title: "Settings",     sub: "Theme & Glass",       glyph: "⚙" },
                            { id: "security", title: "Security",     sub: "AppArmor & firewall", glyph: "🛡" },
                            { id: "theme",    title: "Appearance",   sub: "Dark / Light",        glyph: "☀" },
                            { id: "blur",     title: "Glass FX",     sub: "Blur on/off",         glyph: "◈" },
                            { id: "rtl",      title: "RTL Mode",     sub: "English / Persian",   glyph: "⇄" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            visible: launcherPopover.searchQuery === "" ||
                                     modelData.title.toLowerCase().indexOf(launcherPopover.searchQuery) !== -1 ||
                                     modelData.sub.toLowerCase().indexOf(launcherPopover.searchQuery) !== -1
                            Layout.fillWidth: true
                            Layout.preferredHeight: 92
                            radius: 14
                            color: appArea.containsMouse ? AsirTheme.accentSoft : AsirTheme.glassFillSubtle
                            border.width: 1
                            border.color: appArea.containsMouse ? AsirTheme.accent : AsirTheme.glassBorderSubtle

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.glyph
                                    font.pixelSize: 22
                                    color: AsirTheme.accent
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.title
                                    font.family: AsirTheme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: AsirTheme.textPrimary
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.sub
                                    font.family: AsirTheme.fontFamily
                                    font.pixelSize: 10
                                    color: AsirTheme.textMuted
                                }
                            }

                            MouseArea {
                                id: appArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.id === "terminal") { shellWindow.toggleTerminal(); return; }
                                    else if (modelData.id === "files") shellWindow.launchDesktop("org.kde.dolphin.desktop");
                                    else if (modelData.id === "welcome") shellWindow.welcomeOpen = true;
                                    else if (modelData.id === "settings") shellWindow.settingsOpen = true;
                                    else if (modelData.id === "security") shellWindow.securityOpen = true;
                                    else if (modelData.id === "theme") AsirTheme.darkMode = !AsirTheme.darkMode;
                                    else if (modelData.id === "blur") AsirTheme.blurEnabled = !AsirTheme.blurEnabled;
                                    else if (modelData.id === "rtl") AsirTheme.activeLocale = AsirTheme.isRtl ? "en_US" : "fa_IR";
                                    shellWindow.launcherOpen = false;
                                }
                            }
                        }
                    }
                }

                // Signed-in user footer (live)
                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    radius: 12
                    color: AsirTheme.glassFillSubtle
                    border.width: 1
                    border.color: AsirTheme.glassBorderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12

                        Rectangle {
                            width: 26; height: 26; radius: 13
                            color: AsirTheme.accent
                            Text {
                                anchors.centerIn: parent
                                text: sys.userName.charAt(0).toUpperCase()
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: "#FFFFFF"
                            }
                        }
                        Text {
                            text: sys.userName + "  •  " + sys.hostname
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: AsirTheme.textPrimary
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: sys.sessionType
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 11
                            color: AsirTheme.textMuted
                        }
                    }
                }
            }
        }

        // 6. Quick Settings / Control Center popover
        AsirGlass {
            id: quickSettingsPopover
            visible: shellWindow.quickSettingsOpen
            anchors.top: topPanel.bottom
            anchors.right: parent.right
            anchors.topMargin: 10
            anchors.rightMargin: 14
            width: 340
            height: qsCol.implicitHeight + 36
            radius: 20
            strong: true
            backdropSource: wallpaper
            backdropRoot: rootCanvas
            z: 80

            ColumnLayout {
                id: qsCol
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Quick Settings"
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        color: AsirTheme.textPrimary
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: sys.hostname
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 11
                        color: AsirTheme.textMuted
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        model: [
                            { id: "dark",     label: "Dark Mode",   state: AsirTheme.darkMode },
                            { id: "blur",     label: "Glass Blur",  state: AsirTheme.blurEnabled },
                            { id: "night",    label: "Night Light", state: AsirTheme.nightLight },
                            { id: "terminal", label: "Terminal",    state: shellWindow.terminalOpen }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 48
                            radius: 12
                            color: modelData.state ? AsirTheme.accentSoft : AsirTheme.glassFillSubtle
                            border.width: 1
                            border.color: modelData.state ? AsirTheme.accent : AsirTheme.glassBorderSubtle

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                Text {
                                    text: modelData.label
                                    font.family: AsirTheme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: AsirTheme.textPrimary
                                }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    width: 8; height: 8; radius: 4
                                    color: modelData.state ? AsirTheme.accent : AsirTheme.textMuted
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.id === "dark") AsirTheme.darkMode = !AsirTheme.darkMode;
                                    else if (modelData.id === "blur") AsirTheme.blurEnabled = !AsirTheme.blurEnabled;
                                    else if (modelData.id === "night") AsirTheme.nightLight = !AsirTheme.nightLight;
                                    else if (modelData.id === "terminal") shellWindow.toggleTerminal();
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        text: "Accent Glow"
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 12
                        color: AsirTheme.textSecondary
                    }
                    Row {
                        spacing: 12
                        Repeater {
                            model: [
                                { key: "sapphire", hex: "#4C8DFF" },
                                { key: "emerald",  hex: "#10B981" },
                                { key: "amethyst", hex: "#8B5CF6" },
                                { key: "amber",    hex: "#F59E0B" },
                                { key: "crimson",  hex: "#F43F5E" },
                                { key: "graphite", hex: "#64748B" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: 28; height: 28; radius: 14
                                color: modelData.hex
                                border.width: AsirTheme.accentKey === modelData.key ? 3 : 1
                                border.color: AsirTheme.accentKey === modelData.key ? "#FFFFFF" : AsirTheme.glassBorder

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AsirTheme.accentKey = modelData.key
                                }
                            }
                        }
                    }
                }
            }
        }

        // 7. Calendar popover
        AsirGlass {
            id: calendarPopover
            visible: shellWindow.calendarOpen
            anchors.top: topPanel.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 10
            width: 340
            height: calCol.implicitHeight + 36
            radius: 20
            strong: true
            backdropSource: wallpaper
            backdropRoot: rootCanvas
            z: 80

            ColumnLayout {
                id: calCol
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

                Text {
                    text: shellWindow.clockTime
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 32
                    font.weight: Font.Light
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: shellWindow.dateFull
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 13
                    color: AsirTheme.accent
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: AsirTheme.glassBorderSubtle }
                Text {
                    text: "Notifications are not connected yet."
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 12
                    color: AsirTheme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        // 8. Draggable Glass Window: Settings
        AsirGlass {
            id: settingsWin
            visible: shellWindow.settingsOpen
            x: Math.round((parent.width - width) / 2) + 60
            y: 100
            width: 560
            height: 410
            radius: 20
            strong: true
            backdropSource: wallpaper
            backdropRoot: rootCanvas
            z: 60

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 16

                RowLayout {
                    Layout.fillWidth: true
                    Item {
                        Layout.fillWidth: true
                        height: 28
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "AsirOS System Settings — Appearance & Glass"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            color: AsirTheme.textPrimary
                        }
                        DragHandler { target: settingsWin }
                    }
                    Rectangle {
                        width: 28; height: 28; radius: 14
                        color: closeSetArea.containsMouse ? AsirTheme.danger : AsirTheme.glassFillSubtle
                        Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 12; color: AsirTheme.textPrimary }
                        MouseArea {
                            id: closeSetArea
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: shellWindow.settingsOpen = false
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: AsirTheme.glassBorderSubtle }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    AsirButton {
                        text: AsirTheme.darkMode ? "Switch to Light Mode" : "Switch to Dark Mode"
                        primary: true
                        onClicked: AsirTheme.darkMode = !AsirTheme.darkMode
                    }
                    AsirButton {
                        text: AsirTheme.blurEnabled ? "Glass Blur: ON" : "Glass Blur: OFF"
                        onClicked: AsirTheme.blurEnabled = !AsirTheme.blurEnabled
                    }
                    AsirButton {
                        text: AsirTheme.isRtl ? "Layout: RTL (FA)" : "Layout: LTR (EN)"
                        onClicked: AsirTheme.activeLocale = AsirTheme.isRtl ? "en_US" : "fa_IR"
                    }
                }

                Text {
                    text: "Accent Color Theme"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: AsirTheme.textSecondary
                }

                Row {
                    spacing: 14
                    Repeater {
                        model: [
                            { key: "sapphire", name: "Sapphire", hex: "#4C8DFF" },
                            { key: "emerald",  name: "Emerald",  hex: "#10B981" },
                            { key: "amethyst", name: "Amethyst", hex: "#8B5CF6" },
                            { key: "amber",    name: "Amber",    hex: "#F59E0B" },
                            { key: "crimson",  name: "Crimson",  hex: "#F43F5E" },
                            { key: "graphite", name: "Graphite", hex: "#64748B" }
                        ]
                        delegate: Column {
                            required property var modelData
                            spacing: 4
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 34; height: 34; radius: 17
                                color: modelData.hex
                                border.width: AsirTheme.accentKey === modelData.key ? 3 : 1
                                border.color: AsirTheme.accentKey === modelData.key ? "#FFFFFF" : AsirTheme.glassBorder
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: AsirTheme.accentKey = modelData.key
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.name
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: 10
                                color: AsirTheme.textMuted
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 14
                    color: AsirTheme.glassFillSubtle
                    border.width: 1
                    border.color: AsirTheme.glassBorderSubtle

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 6
                        Text { text: "About AsirOS 1.0 (Dawn)"; font.family: AsirTheme.fontFamily; font.pixelSize: 13; font.weight: Font.DemiBold; color: AsirTheme.textPrimary }
                        Text { text: sys.osName + "  •  Kernel " + sys.kernelVersion; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                        Text { text: "Desktop: Asir Desktop Environment on " + sys.sessionType + " (KWin 6)"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                        Text { text: "Security: " + (sys.apparmorEnabled ? "AppArmor enabled" : "AppArmor not enabled") + "  •  " + sys.firewallState; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: sys.apparmorEnabled ? AsirTheme.success : AsirTheme.warning }
                    }
                }
            }
        }

        // 9. Draggable Glass Window: Welcome
        AsirGlass {
            id: welcomeWin
            visible: shellWindow.welcomeOpen
            x: Math.round((parent.width - width) / 2)
            y: 120
            width: 520
            height: 340
            radius: 20
            strong: true
            backdropSource: wallpaper
            backdropRoot: rootCanvas
            z: 61

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Item {
                        Layout.fillWidth: true; height: 28
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Welcome to AsirOS 1.0 — Dawn"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 16; font.weight: Font.DemiBold; color: AsirTheme.textPrimary
                        }
                        DragHandler { target: welcomeWin }
                    }
                    Rectangle {
                        width: 28; height: 28; radius: 14
                        color: closeWelArea.containsMouse ? AsirTheme.danger : AsirTheme.glassFillSubtle
                        Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 12; color: AsirTheme.textPrimary }
                        MouseArea {
                            id: closeWelArea
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: shellWindow.welcomeOpen = false
                        }
                    }
                }

                Text {
                    text: "A Wayland desktop on Ubuntu 26.04 LTS. The Terminal runs your real Ubuntu login shell; the status shown here is read from the running system."
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 13
                    color: AsirTheme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        model: [
                            { t: "Glassmorphism ADE", d: "Live backdrop blur, floating panels and dock." },
                            { t: "Real Terminal", d: "Your Ubuntu bash, embedded in the desktop." },
                            { t: "Native RTL & Fonts", d: "Inter, JetBrains Mono & Vazirmatn for English, Persian & Arabic." },
                            { t: "Wayland + PipeWire", d: "KWin 6 compositing with XWayland compatibility." }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 12
                            color: AsirTheme.glassFillSubtle
                            border.width: 1
                            border.color: AsirTheme.glassBorderSubtle
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 12; spacing: 4
                                Text { text: modelData.t; font.family: AsirTheme.fontFamily; font.pixelSize: 13; font.weight: Font.DemiBold; color: AsirTheme.accent }
                                Text { text: modelData.d; font.family: AsirTheme.fontFamily; font.pixelSize: 11; color: AsirTheme.textSecondary; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            }
                        }
                    }
                }
            }
        }

        // 10. Draggable Glass Window: Security (live)
        AsirGlass {
            id: securityWin
            visible: shellWindow.securityOpen
            x: Math.round((parent.width - width) / 2) + 100
            y: 140
            width: 480
            height: 310
            radius: 20
            strong: true
            backdropSource: wallpaper
            backdropRoot: rootCanvas
            z: 62

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Item {
                        Layout.fillWidth: true; height: 28
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Security Posture (live)"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 16; font.weight: Font.DemiBold; color: AsirTheme.textPrimary
                        }
                        DragHandler { target: securityWin }
                    }
                    Rectangle {
                        width: 28; height: 28; radius: 14
                        color: closeSecArea.containsMouse ? AsirTheme.danger : AsirTheme.glassFillSubtle
                        Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 12; color: AsirTheme.textPrimary }
                        MouseArea {
                            id: closeSecArea
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: shellWindow.securityOpen = false
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    radius: 10
                    color: AsirTheme.glassFillSubtle
                    border.width: 1
                    border.color: AsirTheme.glassBorderSubtle
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        Text { text: "AppArmor (mandatory access control)"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; color: AsirTheme.textPrimary }
                        Item { Layout.fillWidth: true }
                        Text { text: sys.apparmorEnabled ? "● Enabled" : "● Not enabled"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: sys.apparmorEnabled ? AsirTheme.success : AsirTheme.warning }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    radius: 10
                    color: AsirTheme.glassFillSubtle
                    border.width: 1
                    border.color: AsirTheme.glassBorderSubtle
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        Text { text: "Firewall (nftables)"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; color: AsirTheme.textPrimary }
                        Item { Layout.fillWidth: true }
                        Text { text: sys.firewallState; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    radius: 10
                    color: AsirTheme.glassFillSubtle
                    border.width: 1
                    border.color: AsirTheme.glassBorderSubtle
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        Text { text: "Kernel"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; color: AsirTheme.textPrimary }
                        Item { Layout.fillWidth: true }
                        Text { text: sys.kernelVersion; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    radius: 10
                    color: AsirTheme.glassFillSubtle
                    border.width: 1
                    border.color: AsirTheme.glassBorderSubtle
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        Text { text: "Display session"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; color: AsirTheme.textPrimary }
                        Item { Layout.fillWidth: true }
                        Text { text: sys.sessionType; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                    }
                }
            }
        }

        // 11. Terminal window: the real Ubuntu login shell on a PTY
        AsirGlass {
            id: terminalWin
            visible: shellWindow.terminalOpen
            x: Math.round((parent.width - width) / 2)
            y: 110
            width: 780
            height: 460
            radius: 18
            strong: true
            backdropSource: wallpaper
            backdropRoot: rootCanvas
            z: 65

            onVisibleChanged: {
                if (visible) {
                    term.start(100, 28);
                    keyTarget.forceActiveFocus();
                }
            }

            // Title bar (drag to move)
            Item {
                id: termTitle
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 42

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Terminal — " + sys.userName + "@" + sys.hostname + "  •  " + sys.osName
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
                DragHandler { target: terminalWin }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26; height: 26; radius: 13
                    color: closeTermArea.containsMouse ? AsirTheme.danger : AsirTheme.glassFillSubtle
                    Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 11; color: AsirTheme.textPrimary }
                    MouseArea {
                        id: closeTermArea
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: shellWindow.terminalOpen = false
                    }
                }
            }

            // Terminal screen
            Rectangle {
                id: termBody
                anchors.top: termTitle.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 12
                anchors.topMargin: 0
                radius: 12
                color: AsirTheme.darkMode ? "#CC070B14" : "#F2FFFFFF"
                border.width: 1
                border.color: AsirTheme.glassBorderSubtle
                clip: true

                Flickable {
                    id: termFlick
                    anchors.fill: parent
                    anchors.margins: 12
                    clip: true
                    contentWidth: width
                    contentHeight: termText.paintedHeight
                    boundsBehavior: Flickable.StopAtBounds

                    TextEdit {
                        id: termText
                        width: termFlick.width
                        text: term.output
                        readOnly: true
                        activeFocusOnPress: false
                        selectByMouse: false
                        textFormat: TextEdit.PlainText
                        wrapMode: TextEdit.WrapAnywhere
                        font.family: AsirTheme.fontMono
                        font.pixelSize: 13
                        color: AsirTheme.darkMode ? "#E2E8F0" : "#0F172A"
                        onTextChanged: Qt.callLater(function () {
                            termFlick.contentY = Math.max(0, termFlick.contentHeight - termFlick.height);
                        })
                    }
                }

                // Click the screen to focus the terminal; the click still reaches the flickable.
                MouseArea {
                    anchors.fill: parent
                    propagateComposedEvents: true
                    onPressed: function (mouse) {
                        keyTarget.forceActiveFocus();
                        mouse.accepted = false;
                    }
                }
            }

            // Keyboard sink: forwards keys to the shell's pseudo-terminal.
            Item {
                id: keyTarget
                anchors.fill: parent
                focus: terminalWin.visible

                Keys.onPressed: function (event) {
                    var name = "";
                    if (event.modifiers & Qt.ControlModifier) {
                        switch (event.key) {
                        case Qt.Key_A: name = "ctrl-a"; break;
                        case Qt.Key_C: name = "ctrl-c"; break;
                        case Qt.Key_D: name = "ctrl-d"; break;
                        case Qt.Key_E: name = "ctrl-e"; break;
                        case Qt.Key_K: name = "ctrl-k"; break;
                        case Qt.Key_L: name = "ctrl-l"; break;
                        case Qt.Key_U: name = "ctrl-u"; break;
                        case Qt.Key_W: name = "ctrl-w"; break;
                        case Qt.Key_Z: name = "ctrl-z"; break;
                        }
                    } else {
                        switch (event.key) {
                        case Qt.Key_Return:
                        case Qt.Key_Enter: name = "enter"; break;
                        case Qt.Key_Backspace: name = "backspace"; break;
                        case Qt.Key_Tab: name = "tab"; break;
                        case Qt.Key_Escape: name = "escape"; break;
                        case Qt.Key_Up: name = "up"; break;
                        case Qt.Key_Down: name = "down"; break;
                        case Qt.Key_Left: name = "left"; break;
                        case Qt.Key_Right: name = "right"; break;
                        case Qt.Key_Home: name = "home"; break;
                        case Qt.Key_End: name = "end"; break;
                        case Qt.Key_Delete: name = "delete"; break;
                        }
                    }
                    if (name !== "") {
                        term.sendKey(name);
                        event.accepted = true;
                    } else if (event.text && event.text.length > 0 && !(event.modifiers & Qt.ControlModifier)) {
                        term.sendText(event.text);
                        event.accepted = true;
                    }
                }
            }
        }

        // 12. Subtle Night Light warm tint overlay
        Rectangle {
            anchors.fill: parent
            visible: AsirTheme.nightLight
            color: "#22FF9E40"
            z: 99
        }
    }
}
