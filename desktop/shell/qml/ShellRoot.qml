import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

Window {
    id: shellWindow
    visible: true
    visibility: Window.FullScreen
    flags: Qt.FramelessWindowHint | Qt.Window
    width: Screen.width > 0 ? Screen.width : 1280
    height: Screen.height > 0 ? Screen.height : 800
    title: "AsirOS 1.0 — Dawn"
    color: AsirTheme.canvas

    property int currentDesktop: 1
    property bool launcherOpen: false
    property bool quickSettingsOpen: false
    property bool calendarOpen: false
    property bool settingsOpen: false
    property bool welcomeOpen: false
    property bool securityOpen: false
    // Real system state from Ubuntu's own tools, via /usr/libexec/asiros-system (AsirSystem.qml).
    readonly property real volumeLevel: sys.volume
    property real brightnessLevel: 0.88
    property string clockTime: Qt.formatTime(new Date(), "HH:mm")
    property string clockFull: Qt.formatDateTime(new Date(), "ddd, MMM d  •  HH:mm")
    property string dateFull: Qt.formatDate(new Date(), "dddd, MMMM d, yyyy")

    AsirSystem { id: sys }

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
    // Routed through asiros-launch: xdg-open on a file:// .desktop URL opens the file rather
    // than running the application. asiros-launch accepts "name" or "name.desktop".
    function launchDesktop(entryName) {
        launchApp(entryName);
    }

    function closePopovers() {
        launcherOpen = false;
        quickSettingsOpen = false;
        calendarOpen = false;
    }

    // Starts an installed application through /usr/libexec/asiros-launch (asiros-launch: URLs).
    function launchApp(appId) {
        closePopovers();
        Qt.openUrlExternally("asiros-launch:" + appId);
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

        // 2. KDE Plasma 6-Style Floating Glass Top Panel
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

                        // Glowing AsirOS Emblem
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

                // Subtle separator
                Rectangle {
                    width: 1
                    height: 18
                    color: AsirTheme.glassBorderSubtle
                }

                // Virtual Desktop Switcher (Plasma 6 Pager Pills)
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

                Text {
                    text: "Dawn Desktop " + shellWindow.currentDesktop
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 12
                    color: AsirTheme.textMuted
                    Layout.leftMargin: 6
                }

                Item { Layout.fillWidth: true }

                // Center Clock Pill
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

                // Quick Dark/Light Pill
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

                // System Tray / Quick Settings Trigger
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

                        // Security Shield active dot
                        Row {
                            spacing: 4
                            Rectangle {
                                width: 8; height: 8; radius: 4
                                anchors.verticalCenter: parent.verticalCenter
                                color: !sys.ready ? AsirTheme.textMuted
                                     : (sys.security.firewall && sys.security.apparmor) ? AsirTheme.success
                                     : AsirTheme.warning
                            }
                            Text {
                                text: !sys.ready ? "…"
                                    : (sys.security.firewall && sys.security.apparmor) ? "Protected" : "Check security"
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: 12
                                color: AsirTheme.textSecondary
                            }
                        }

                        Text {
                            text: "⇅"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 12
                            color: sys.net.state === "connected" ? AsirTheme.textPrimary : AsirTheme.textMuted
                        }

                        Text {
                            text: !sys.audio.ok ? "♫ —" : sys.muted ? "♫ Muted" : "♫ " + Math.round(shellWindow.volumeLevel * 100) + "%"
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

        // 3. Desktop Glass Widgets Layer (Plasma-style Floating Widgets)
        ColumnLayout {
            anchors.left: parent.left
            anchors.top: topPanel.bottom
            anchors.leftMargin: 36
            anchors.topMargin: 34
            spacing: 18
            z: 5

            // Hero Clock & Dawn Welcome Glass Widget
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
                        text: "AsirOS 1.0 Dawn  •  Asir Desktop Environment"
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 12
                        color: AsirTheme.textMuted
                    }

                    // Status Chips
                    Flow {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 8

                        Repeater {
                            model: ["KWin 6 Wayland", "Qt 6.10", "AppArmor", "nftables"]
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
                            text: "Appearance"
                            primary: true
                            implicitHeight: 36
                            onClicked: shellWindow.settingsOpen = true
                        }

                        AsirButton {
                            text: "Welcome Tour"
                            implicitHeight: 36
                            onClicked: shellWindow.welcomeOpen = true
                        }
                    }
                }
            }

            // Compact System & Audio Telemetry Glass Widget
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
                            text: "System Telemetry"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: AsirTheme.textPrimary
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: sys.osInfo.name || "Ubuntu"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: AsirTheme.success
                        }
                    }

                    Repeater {
                        model: [
                            { label: "CPU", detail: sys.ready ? "load " + sys.info.cpu.load1 + " · " + sys.info.cpu.cores + " cores" : "…", pct: sys.cpuPct, col: AsirTheme.accent },
                            { label: "Memory", detail: Math.round(sys.memPct * 100) + "% used", pct: sys.memPct, col: AsirTheme.success },
                            { label: "Disk (/)", detail: Math.round(sys.diskPct * 100) + "% used", pct: sys.diskPct, col: AsirTheme.accentHover }
                        ]
                        delegate: ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.label
                                    font.family: AsirTheme.fontFamily
                                    font.pixelSize: 12
                                    color: AsirTheme.textSecondary
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: modelData.detail
                                    font.family: AsirTheme.fontFamily
                                    font.pixelSize: 11
                                    color: AsirTheme.textMuted
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 5
                                radius: 3
                                color: AsirTheme.glassBorderSubtle
                                Rectangle {
                                    width: parent.width * modelData.pct
                                    height: parent.height
                                    radius: 3
                                    color: modelData.col
                                }
                            }
                        }
                    }
                }
            }
        }

        // 4. KDE Plasma 6-Style Floating Glass Application Dock (Bottom Center)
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
                        { id: "terminal", name: "Terminal", glyph: "⌨", tint: "#22C55E", active: false, app: "org.kde.konsole" },
                        { id: "files",    name: "Files",    glyph: "▤", tint: "#F97316", active: false, app: "org.kde.dolphin" },
                        { id: "store",    name: "App Store", glyph: "🛍", tint: "#EC4899", active: false, app: "org.kde.discover" },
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
                                } else if (dockItem.modelData.id === "security") {
                                    shellWindow.securityOpen = !shellWindow.securityOpen;
                                } else if (dockItem.modelData.id === "terminal") {
                                    shellWindow.launchDesktop("org.kde.konsole.desktop");
                                } else if (dockItem.modelData.id === "files") {
                                    shellWindow.launchDesktop("org.kde.dolphin.desktop");
                                } else if (dockItem.modelData.id === "theme") {
                                    AsirTheme.darkMode = !AsirTheme.darkMode;
                                } else if (dockItem.modelData.app) {
                                    shellWindow.launchApp(dockItem.modelData.app);
                                }
                            }
                        }
                    }
                }
            }
        }

        // 5. Kickoff-Style Glass Application Launcher Popover
        AsirGlass {
            id: launcherPopover
            visible: shellWindow.launcherOpen
            anchors.top: topPanel.bottom
            anchors.left: parent.left
            anchors.topMargin: 10
            anchors.leftMargin: 14
            width: 460
            height: Math.min(700, rootCanvas.height - topPanel.height - 110)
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
                    text: "Pinned Applications"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: AsirTheme.textMuted
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 4
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: [
                            { id: "terminal", title: "Terminal",     sub: "Konsole",         glyph: "⌨", app: "org.kde.konsole" },
                            { id: "files",    title: "Files",        sub: "Dolphin",         glyph: "▤", app: "org.kde.dolphin" },
                            { id: "store",    title: "App Store",    sub: "Install apps",    glyph: "🛍", app: "org.kde.discover" },
                            { id: "welcome",  title: "Asir Welcome", sub: "Getting Started", glyph: "✦" },
                            { id: "settings", title: "Settings",     sub: "Theme & Glass",   glyph: "⚙" },
                            { id: "security", title: "Security",     sub: "AppArmor & FW",   glyph: "🛡" },
                            { id: "theme",    title: "Appearance",   sub: "Dark / Light",    glyph: "☀" },
                            { id: "blur",     title: "Glass FX",     sub: AsirTheme.blurEnabled ? "Blur On" : "Blur Off", glyph: "◈" },
                            { id: "rtl",      title: "RTL Mode",     sub: AsirTheme.isRtl ? "Persian/Arabic" : "English LTR", glyph: "⇄" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            visible: launcherPopover.searchQuery === "" ||
                                     modelData.title.toLowerCase().indexOf(launcherPopover.searchQuery) !== -1 ||
                                     modelData.sub.toLowerCase().indexOf(launcherPopover.searchQuery) !== -1
                            Layout.fillWidth: true
                            Layout.preferredHeight: 70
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
                                    if (modelData.app) { shellWindow.launchApp(modelData.app); return; }
                                    if (modelData.id === "welcome") shellWindow.welcomeOpen = true;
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

                Text {
                    text: "All Applications"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: AsirTheme.textMuted
                }

                // Every installed application, including those installed from the App Store.
                AsirAppGrid {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    query: launcherPopover.searchQuery
                    onLaunched: shellWindow.closePopovers()
                }

                // User profile footer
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
                                text: "A"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: "#FFFFFF"
                            }
                        }
                        Text {
                            text: "asir  •  AsirOS 1.0 Live"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: AsirTheme.textPrimary
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "Wayland"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 11
                            color: AsirTheme.textMuted
                        }
                    }
                }
            }
        }

        // 6. Plasma Quick Settings / Control Center Popover (Top Right)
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
                        text: "ADE Control Center"
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 11
                        color: AsirTheme.textMuted
                    }
                }

                // Glass Toggle Tiles (2x2)
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        model: [
                            { id: "dark",  label: "Dark Mode",    state: AsirTheme.darkMode },
                            { id: "blur",  label: "Glass Blur",   state: AsirTheme.blurEnabled },
                            { id: "night", label: "Night Light",  state: AsirTheme.nightLight },
                            { id: "dnd",   label: "Do Not Disturb", state: AsirTheme.doNotDisturb }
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
                                    else if (modelData.id === "dnd") AsirTheme.doNotDisturb = !AsirTheme.doNotDisturb;
                                }
                            }
                        }
                    }
                }

                // Volume Slider
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "PipeWire Volume"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: !sys.audio.ok ? "no output" : sys.muted ? "Muted" : Math.round(volSlider.value * 100) + "%"
                            font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textPrimary
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sys.toggleMute() }
                        }
                    }
                    Slider {
                        id: volSlider
                        Layout.fillWidth: true
                        enabled: sys.audio.ok === true
                        from: 0.0; to: 1.0
                        onMoved: sys.setVolume(value)      // wpctl set-volume @DEFAULT_AUDIO_SINK@
                        Binding on value { value: shellWindow.volumeLevel; when: !volSlider.pressed }
                    }
                }

                // Network (nmcli)
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: sys.net.state === "connected" ? "Network · " + sys.net.connection
                            : "Network · " + (sys.net.state || "unknown")
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary
                    }
                    Rectangle {
                        implicitWidth: wifiLabel.implicitWidth + 18; implicitHeight: 26; radius: 13
                        color: sys.net.wifi ? AsirTheme.accentSoft : AsirTheme.glassFillSubtle
                        border.width: 1
                        border.color: sys.net.wifi ? AsirTheme.accent : AsirTheme.glassBorderSubtle
                        Text { id: wifiLabel; anchors.centerIn: parent; text: sys.net.wifi ? "Wi-Fi on" : "Wi-Fi off"
                               font.family: AsirTheme.fontFamily; font.pixelSize: 11; color: AsirTheme.textPrimary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sys.setWifi(!sys.net.wifi) }
                    }
                }

                // Session & power (loginctl / systemctl, authorised by logind + polkit)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [
                            { id: "logout",   label: "Log Out" },
                            { id: "suspend",  label: "Sleep" },
                            { id: "reboot",   label: "Restart" },
                            { id: "poweroff", label: "Power Off" }
                        ]
                        delegate: Rectangle {
                            id: powerButton
                            required property var modelData
                            // Ending the session needs a second click within 3 s; Sleep acts at once.
                            property bool armed: false
                            Layout.fillWidth: true
                            implicitHeight: 32
                            radius: 10
                            color: armed ? AsirTheme.danger : powerArea.containsMouse ? AsirTheme.accentSoft : AsirTheme.glassFillSubtle
                            border.width: 1
                            border.color: powerArea.containsMouse ? AsirTheme.accent : AsirTheme.glassBorderSubtle
                            Text { anchors.centerIn: parent; text: powerButton.armed ? "Confirm?" : modelData.label
                                   font.family: AsirTheme.fontFamily; font.pixelSize: 11
                                   color: powerButton.armed ? "#FFFFFF" : AsirTheme.textPrimary }
                            Timer { id: disarm; interval: 3000; onTriggered: powerButton.armed = false }
                            MouseArea {
                                id: powerArea
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.id !== "suspend" && !powerButton.armed) {
                                        powerButton.armed = true;
                                        disarm.restart();
                                        return;
                                    }
                                    powerButton.armed = false;
                                    shellWindow.closePopovers();
                                    sys.power(modelData.id);
                                }
                            }
                        }
                    }
                }

                // Accent Color Picker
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

        // 7. Calendar & Notification Center Popover (Top Center)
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
                    text: AsirTheme.doNotDisturb ? "Do Not Disturb is active." : "No new notifications — all security services healthy."
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 12
                    color: AsirTheme.textSecondary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        // 8. Draggable Glass Window: System Settings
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

                // Draggable Titlebar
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
                        Text { text: "Base: Ubuntu 26.04 LTS (Resolute)  •  Compositor: KWin 6 Wayland"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                        Text { text: "UI Stack: Qt 6.10 QML + AsirDesign Glassmorphism  •  Audio: PipeWire"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary }
                        Text { text: "Security: AppArmor Enforcing, nftables Default-Deny, Hardened sysctl"; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.success }
                    }
                }
            }
        }

        // 9. Draggable Glass Window: AsirOS 1.0 Welcome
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
                    text: "A modern, secure, Wayland-native Linux desktop built on Ubuntu 26.04 LTS with KWin 6 and the Asir Design System."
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
                            { t: "Glassmorphism ADE", d: "Live backdrop blur, floating Plasma panels & dock." },
                            { t: "Hardened Core", d: "AppArmor enforcing, nftables firewall, zero default passwords." },
                            { t: "Native RTL & Fonts", d: "Inter, JetBrains Mono & Vazirmatn for English, Persian & Arabic." },
                            { t: "Wayland + PipeWire", d: "Smooth KWin 6 compositing with XWayland compatibility." }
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

        // 10. Draggable Glass Window: Security Center
        AsirGlass {
            id: securityWin
            visible: shellWindow.securityOpen
            x: Math.round((parent.width - width) / 2) + 100
            y: 140
            width: 460
            height: 300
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
                            text: "AsirOS Security Posture"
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

                Repeater {
                    model: [
                        { k: "nftables Firewall", v: sys.security.firewall ? "Active (default-deny inbound)" : "Not active", ok: sys.security.firewall === true },
                        { k: "AppArmor MAC", v: sys.security.apparmor ? "Enabled" : "Not enabled", ok: sys.security.apparmor === true },
                        { k: "Kernel Hardening", v: sys.security.hardening ? "sysctl 99-zz-asiros applied" : "Not applied", ok: sys.security.hardening === true },
                        { k: "Display Server", v: sys.security.wayland ? "Wayland (KWin 6)" : "Not Wayland", ok: sys.security.wayland === true },
                        { k: "Root Account", v: "Locked at build · verify: sudo passwd -S root", ok: null }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 36
                        radius: 10
                        color: AsirTheme.glassFillSubtle
                        border.width: 1
                        border.color: AsirTheme.glassBorderSubtle
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                            Text { text: modelData.k; font.family: AsirTheme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; color: AsirTheme.textPrimary }
                            Item { Layout.fillWidth: true }
                            Text { text: "● " + modelData.v; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: modelData.ok === null ? AsirTheme.textMuted : modelData.ok ? AsirTheme.success : AsirTheme.danger }
                        }
                    }
                }
            }
        }

        // Subtle Night Light warm tint overlay
        Rectangle {
            anchors.fill: parent
            visible: AsirTheme.nightLight
            color: "#22FF9E40"
            z: 99
        }
    }
}
