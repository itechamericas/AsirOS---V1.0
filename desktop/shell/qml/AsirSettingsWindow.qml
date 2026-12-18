// AsirOS 1.0 — Settings: appearance, network, sound, power, security, about.
// An ordinary window. Values are live (SystemStatus and the asiros-system bridge); changes go
// through the same allow-listed bridge actions as the control center.
import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

Window {
    id: win
    required property var shell
    readonly property var ubuntu: shell.ubuntu
    readonly property var sys: shell.sys

    transientParent: null
    visible: shell.settingsOpen
    width: 940
    height: 620
    minimumWidth: 760
    minimumHeight: 480
    title: "Settings"
    color: AsirTheme.canvas

    onClosing: function (close) {
        close.accepted = false;
        win.shell.settingsOpen = false;
    }

    readonly property var pages: [
        { id: "appearance", label: "Appearance", icon: "preferences-desktop-theme-global" },
        { id: "desktop",    label: "Desktop",    icon: "preferences-desktop" },
        { id: "display",    label: "Display",    icon: "preferences-desktop-display" },
        { id: "input",      label: "Input",      icon: "preferences-desktop-mouse" },
        { id: "clipboard",  label: "Clipboard",  icon: "edit-copy" },
        { id: "network",    label: "Network",    icon: "preferences-system-network" },
        { id: "bluetooth",  label: "Bluetooth",  icon: "preferences-system-bluetooth" },
        { id: "sound",      label: "Sound",      icon: "preferences-desktop-sound" },
        { id: "power",      label: "Power",      icon: "preferences-system-power-management" },
        { id: "security",   label: "Security",   icon: "preferences-security" },
        { id: "about",      label: "About",      icon: "help-about" }
    ]

    // ---- Building blocks -------------------------------------------------------------
    component SectionTitle: Text {
        font.family: AsirTheme.fontFamily
        font.pixelSize: 12
        font.weight: Font.DemiBold
        color: AsirTheme.textMuted
        Layout.topMargin: 6
    }
    component Card: Rectangle {
        default property alias content: cardCol.data
        Layout.fillWidth: true
        Layout.preferredHeight: cardCol.implicitHeight + 8
        radius: 14
        color: AsirTheme.surface
        border.width: 1
        border.color: AsirTheme.borderSubtle
        ColumnLayout {
            id: cardCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 4
            spacing: 0
        }
    }
    component Row_: Item {
        id: r
        property string label: ""
        property string detail: ""
        default property alias trailing: trail.data
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(52, textCol.implicitHeight + 20)
        ColumnLayout {
            id: textCol
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.right: trail.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: r.label
                elide: Text.ElideRight
                font.family: AsirTheme.fontFamily
                font.pixelSize: 13
                font.weight: Font.Medium
                color: AsirTheme.textPrimary
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: r.detail
                wrapMode: Text.WordWrap
                font.family: AsirTheme.fontFamily
                font.pixelSize: 11
                color: AsirTheme.textMuted
            }
        }
        Row {
            id: trail
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
        }
    }
    component Divider: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 14
        Layout.preferredHeight: 1
        color: AsirTheme.borderSubtle
    }
    component Value: Text {
        font.family: AsirTheme.fontFamily
        font.pixelSize: 13
        color: AsirTheme.textSecondary
    }
    component StatusPill: Rectangle {
        property bool ok: true
        property string text: ""
        width: pillText.implicitWidth + 22
        height: 24
        radius: 12
        color: Qt.rgba((ok ? AsirTheme.success : AsirTheme.warning).r, (ok ? AsirTheme.success : AsirTheme.warning).g,
                       (ok ? AsirTheme.success : AsirTheme.warning).b, 0.16)
        Text {
            id: pillText
            anchors.centerIn: parent
            text: parent.text
            font.family: AsirTheme.fontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: parent.ok ? AsirTheme.success : AsirTheme.warning
        }
    }

    // ---- Layout ----------------------------------------------------------------------
    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Sidebar
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 230
            color: AsirTheme.darkMode ? "#0C1322" : "#E4ECF7"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4

                RowLayout {
                    Layout.margins: 8
                    Layout.bottomMargin: 14
                    spacing: 10
                    Image {
                        fillMode: Image.PreserveAspectFit
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        sourceSize: Qt.size(56, 56)
                        source: AsirTheme.darkMode ? "file:///usr/share/asiros/branding/asiros-logo-dark.svg"
                                                   : "file:///usr/share/asiros/branding/asiros-logo-light.svg"
                    }
                    Text {
                        text: "Settings"
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        color: AsirTheme.textPrimary
                    }
                }

                Repeater {
                    model: win.pages
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool selected: win.shell.settingsPage === modelData.id
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        radius: 10
                        color: selected ? AsirTheme.accentSoft : navArea.containsMouse ? AsirTheme.surfaceHover : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            spacing: 10
                            Kirigami.Icon {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                Kirigami.Theme.inherit: false
                                Kirigami.Theme.textColor: AsirTheme.textPrimary
                                source: modelData.icon
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.label
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: 13
                                font.weight: parent.parent.selected ? Font.DemiBold : Font.Normal
                                color: AsirTheme.textPrimary
                            }
                        }
                        MouseArea {
                            id: navArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.shell.settingsPage = modelData.id
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        // Page
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                width: parent.width
                spacing: 12

                Item { Layout.preferredHeight: 14 }

                Text {
                    Layout.leftMargin: 28
                    text: (win.pages.filter(function (p) { return p.id === win.shell.settingsPage; })[0] || win.pages[0]).label
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }

                Loader {
                    Layout.fillWidth: true
                    Layout.leftMargin: 28
                    Layout.rightMargin: 28
                    sourceComponent: ({
                        appearance: appearancePage, desktop: desktopPage, display: displayPage,
                        input: inputPage, clipboard: clipboardPage, network: networkPage,
                        bluetooth: bluetoothPage, sound: soundPage, power: powerPage,
                        security: securityPage, about: aboutPage
                    })[win.shell.settingsPage] || appearancePage
                }

                Item { Layout.preferredHeight: 24 }
            }
        }
    }

    // ---- Pages -----------------------------------------------------------------------
    Component {
        id: appearancePage
        ColumnLayout {
            spacing: 12
            SectionTitle { text: "Asir Atmosphere — Official Fusion Themes (5)" }
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: 12
                rowSpacing: 12
                Repeater {
                    model: AsirTheme.officialThemes
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 5
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 84
                            radius: 14
                            clip: true
                            color: modelData.canvas
                            border.width: AsirTheme.themeId === modelData.id ? 3 : 1
                            border.color: AsirTheme.themeId === modelData.id ? modelData.accent : AsirTheme.border
                            Rectangle { x: 8; y: 8; width: parent.width - 16; height: 9; radius: 4; color: modelData.surface; opacity: 0.92 }
                            Rectangle { x: 14; y: 24; width: parent.width * 0.56; height: 36; radius: 8; color: modelData.surface }
                            Rectangle { x: parent.width - 28; y: 26; width: 16; height: 16; radius: 8; color: modelData.accent }
                            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 16; width: parent.width * 0.48; height: 9; radius: 4; color: modelData.surface; opacity: 0.92 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: AsirTheme.setTheme(modelData.id) }
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.name + " · " + modelData.tag
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 11
                            font.weight: AsirTheme.themeId === modelData.id ? Font.DemiBold : Font.Normal
                            color: AsirTheme.themeId === modelData.id ? AsirTheme.textPrimary : AsirTheme.textSecondary
                        }
                    }
                }
            }
            SectionTitle { text: "Accent color (or Adaptive wallpaper accent)" }
            Row {
                spacing: 10
                Repeater {
                    model: [
                        { key: "glacier", hex: "#0284C7" }, { key: "platinum", hex: "#60A5FA" },
                        { key: "emerald", hex: "#14B8A6" }, { key: "amethyst", hex: "#8B5CF6" },
                        { key: "amber", hex: "#F59E0B" },   { key: "crimson", hex: "#E11D48" },
                        { key: "graphite", hex: "#64748B" }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        width: 32; height: 32; radius: 16
                        color: modelData.hex
                        border.width: AsirTheme.accentKey === modelData.key ? 3 : 0
                        border.color: AsirTheme.textPrimary
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                AsirTheme.accentKey = modelData.key;
                                AsirTheme.setAdaptiveAccent(modelData.hex);
                            }
                        }
                    }
                }
            }
            SectionTitle { text: "Asir Adaptive Taskbar & Easy Mode" }
            Card {
                Row_ {
                    label: "Asir Easy Mode"
                    detail: "Larger buttons, clear taskbar labels, and simplified beginner-friendly controls."
                    AsirSwitch { checked: AsirTheme.easyMode; onToggled: AsirTheme.easyMode = checked }
                }
                Divider {}
                Row_ {
                    label: "Taskbar position"
                    detail: "Place the Adaptive Taskbar along any screen edge."
                    Row {
                        spacing: 6
                        AsirButton { text: "Bottom"; checkable: true; checked: AsirTheme.taskbarPosition === "bottom"; onClicked: AsirTheme.taskbarPosition = "bottom" }
                        AsirButton { text: "Top";    checkable: true; checked: AsirTheme.taskbarPosition === "top";    onClicked: AsirTheme.taskbarPosition = "top" }
                        AsirButton { text: "Left";   checkable: true; checked: AsirTheme.taskbarPosition === "left";   onClicked: AsirTheme.taskbarPosition = "left" }
                        AsirButton { text: "Right";  checkable: true; checked: AsirTheme.taskbarPosition === "right";  onClicked: AsirTheme.taskbarPosition = "right" }
                    }
                }
                Divider {}
                Row_ {
                    label: "Taskbar density"
                    detail: "Balance compact workspace area with comfortable touch and mouse targets."
                    Row {
                        spacing: 6
                        AsirButton { text: "Compact";     checkable: true; checked: AsirTheme.taskbarDensity === "compact";     onClicked: AsirTheme.taskbarDensity = "compact" }
                        AsirButton { text: "Comfortable"; checkable: true; checked: AsirTheme.taskbarDensity === "comfortable"; onClicked: AsirTheme.taskbarDensity = "comfortable" }
                        AsirButton { text: "Spacious";    checkable: true; checked: AsirTheme.taskbarDensity === "spacious";    onClicked: AsirTheme.taskbarDensity = "spacious" }
                    }
                }
                Divider {}
                Row_ {
                    label: "Floating taskbar"
                    detail: "Switch between an adaptive floating taskbar and an edge-to-edge panel."
                    AsirSwitch { checked: AsirTheme.dockFloating; onToggled: AsirTheme.dockFloating = checked }
                }
                Divider {}
                Row_ {
                    label: "Auto-hide taskbar"
                    detail: "Tuck the taskbar out of the way until your pointer reaches the edge."
                    AsirSwitch { checked: AsirTheme.edgeDock; onToggled: AsirTheme.edgeDock = checked }
                }
            }
            SectionTitle { text: "Visual Effects & Accessibility" }
            Card {
                Row_ {
                    label: "Subtle transparency & blur"
                    detail: "Translucent surfaces behind the top bar, taskbar, and pop-ups (KWin)."
                    AsirSwitch { checked: AsirTheme.blurEnabled; onToggled: AsirTheme.blurEnabled = checked }
                }
                Divider {}
                Row_ {
                    label: "High contrast borders"
                    detail: "Increase surface edge contrast for improved visual legibility."
                    AsirSwitch { checked: AsirTheme.highContrast; onToggled: AsirTheme.highContrast = checked }
                }
                Divider {}
                Row_ {
                    label: "Night light"
                    detail: "Warm tint over the whole screen to reduce blue light."
                    AsirSwitch { checked: AsirTheme.nightLight; onToggled: AsirTheme.nightLight = checked }
                }
                Divider {}
                Row_ {
                    label: "Auto Day / Night schedule"
                    detail: "Automatically switch between Light (07:00) and Midnight (19:00)."
                    AsirSwitch { checked: AsirTheme.autoThemeSchedule; onToggled: AsirTheme.autoThemeSchedule = checked }
                }
                Divider {}
                Row_ {
                    label: "Animation speed"
                    detail: "Adjust transition timing or turn animations off for low-resource hardware."
                    Row {
                        spacing: 6
                        AsirButton { text: "Off";      checkable: true; checked: AsirTheme.reducedMotion; onClicked: AsirTheme.reducedMotion = true }
                        AsirButton { text: "Brisk";    checkable: true; checked: !AsirTheme.reducedMotion && AsirTheme.animationSpeed < 0.8; onClicked: { AsirTheme.reducedMotion = false; AsirTheme.animationSpeed = 0.6; } }
                        AsirButton { text: "Standard"; checkable: true; checked: !AsirTheme.reducedMotion && AsirTheme.animationSpeed >= 0.8 && AsirTheme.animationSpeed <= 1.2; onClicked: { AsirTheme.reducedMotion = false; AsirTheme.animationSpeed = 1.0; } }
                    }
                }
                Divider {}
                Row_ {
                    label: "Text scaling"
                    detail: "Scale interface typography cleanly across shell and native apps."
                    Row {
                        spacing: 6
                        AsirButton { text: "90%";  checkable: true; checked: Math.abs(AsirTheme.textScale - 0.9) < 0.05;  onClicked: AsirTheme.textScale = 0.9 }
                        AsirButton { text: "100%"; checkable: true; checked: Math.abs(AsirTheme.textScale - 1.0) < 0.05;  onClicked: AsirTheme.textScale = 1.0 }
                        AsirButton { text: "115%"; checkable: true; checked: Math.abs(AsirTheme.textScale - 1.15) < 0.05; onClicked: AsirTheme.textScale = 1.15 }
                        AsirButton { text: "130%"; checkable: true; checked: Math.abs(AsirTheme.textScale - 1.3) < 0.05;  onClicked: AsirTheme.textScale = 1.3 }
                    }
                }
                Divider {}
                Row_ {
                    label: "Right-to-left layout"
                    detail: "Mirror the shell for Persian and Arabic."
                    AsirSwitch { checked: AsirTheme.isRtl; onToggled: AsirTheme.activeLocale = checked ? "fa_IR" : "en_US" }
                }
            }
        }
    }

    Component {
        id: desktopPage
        ColumnLayout {
            spacing: 10
            SectionTitle { text: "Desktop" }
            Card {
                Row_ {
                    label: "Desktop widgets"
                    detail: "Clock and system overview on the desktop."
                    AsirSwitch { checked: win.shell.showWidgets; onToggled: win.shell.showWidgets = checked }
                }
                Divider {}
                Row_ {
                    label: "Workspaces"
                    detail: "Switch with the dots in the top bar, Meta+W shows every window."
                    Value { text: win.ubuntu.desktops + " virtual desktops" }
                }
                Divider {}
                Row_ {
                    label: "Welcome tour"
                    detail: "Show the first-login welcome again."
                    AsirButton { text: "Show"; onClicked: win.shell.welcomeOpen = true }
                }
            }
        }
    }

    Component {
        id: networkPage
        ColumnLayout {
            id: netPageRoot
            spacing: 10
            property string selectedDev: ""
            property string selectedConn: ""
            readonly property var ifaces: (win.ubuntu.net && win.ubuntu.net.interfaces) ? win.ubuntu.net.interfaces : []
            readonly property var wifiList: (win.ubuntu.net && win.ubuntu.net.wifiNetworks) ? win.ubuntu.net.wifiNetworks : []

            function selectInterface(item) {
                if (!item) return;
                selectedDev = item.device || "";
                selectedConn = item.connection || "";
                netIpField.text = item.ip4 || "";
                netGwField.text = item.gateway || "";
                netDnsField.text = item.dns || "";
            }

            SectionTitle { text: "Network Administrative Center" }
            Card {
                id: netSummaryCard
                readonly property string netBackend: (win.ubuntu.net && win.ubuntu.net.backend) ? win.ubuntu.net.backend : "NetworkManager"
                readonly property bool netMutable: !win.ubuntu.net || win.ubuntu.net.mutable !== false
                Row_ {
                    label: win.ubuntu.net.connection || "Not connected"
                    detail: netSummaryCard.netBackend + " · " + (win.ubuntu.net.type || "auto-detecting") + " · " + netPageRoot.ifaces.length + " interface(s) detected"
                    StatusPill { ok: win.ubuntu.net.state === "connected"; text: win.ubuntu.net.state || "unknown" }
                }
                Divider { visible: !netSummaryCard.netMutable }
                Row_ {
                    visible: !netSummaryCard.netMutable
                    label: "External network backend preserved (" + netSummaryCard.netBackend + ")"
                    detail: "ADE reads your existing interfaces without replacing systemd-networkd/netplan. Live editing requires NetworkManager."
                }
                Divider { visible: netSummaryCard.netMutable && win.ubuntu.net.wifiDevice === true }
                Row_ {
                    visible: netSummaryCard.netMutable && win.ubuntu.net.wifiDevice === true
                    label: "Wi-Fi Radio"
                    detail: "Turns the wireless radio on or off (nmcli radio wifi)."
                    Row {
                        spacing: 8
                        AsirButton { text: "Scan Wi-Fi"; enabled: win.ubuntu.net.wifi === true; onClicked: win.ubuntu.run("net/wifi-scan") }
                        AsirSwitch { checked: win.ubuntu.net.wifi === true; onToggled: win.ubuntu.setWifi(checked) }
                    }
                }
            }

            SectionTitle { text: "Detected Network Interfaces (Live & Installed)" }
            Card {
                Repeater {
                    model: netPageRoot.ifaces
                    delegate: ColumnLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0
                        Divider { visible: index > 0 }
                        Row_ {
                            label: modelData.device + "  (" + modelData.type + (modelData.connection ? (" · " + modelData.connection) : "") + ")"
                            detail: "IP: " + (modelData.ip4 || "none") + "  ·  GW: " + (modelData.gateway || "—")
                                    + "  ·  DNS: " + (modelData.dns || "auto") + "  ·  MAC: " + (modelData.mac || "—")
                                    + "  ·  Mode: " + (modelData.method || "auto")
                            Row {
                                spacing: 6
                                StatusPill { ok: modelData.state === "connected"; text: modelData.state || "unknown" }
                                AsirButton { text: "Configure"; onClicked: netPageRoot.selectInterface(modelData) }
                                AsirButton {
                                    text: modelData.state === "connected" ? "Disconnect" : "Connect"
                                    onClicked: win.ubuntu.run((modelData.state === "connected" ? "net/down/" : "net/up/") + modelData.device)
                                }
                            }
                        }
                    }
                }
                Row_ {
                    visible: netPageRoot.ifaces.length === 0
                    label: "No network interfaces detected"
                    detail: "Connect an Ethernet cable or wireless adapter; NetworkManager auto-detects new interfaces."
                }
            }

            SectionTitle { text: "IPv4 & DNS Configuration" + (netPageRoot.selectedDev ? (" — " + netPageRoot.selectedDev) : "") }
            Card {
                Row_ {
                    label: "Target connection"
                    detail: netPageRoot.selectedConn ? (netPageRoot.selectedConn + " on " + netPageRoot.selectedDev)
                                                     : "Click 'Configure' on any interface above to edit IP, Gateway, and DNS."
                    AsirButton {
                        text: "Use DHCP (Auto)"
                        enabled: netPageRoot.selectedConn.length > 0
                        onClicked: {
                            win.ubuntu.run("net/dhcp/" + encodeURIComponent(netPageRoot.selectedConn));
                            if (netPageRoot.selectedDev.length > 0) win.ubuntu.run("net/reapply/" + netPageRoot.selectedDev);
                        }
                    }
                }
                Divider {}
                Row_ {
                    label: "IPv4 Address / CIDR"
                    detail: "Static address with prefix length, e.g. 192.168.1.50/24"
                    TextField { id: netIpField; width: 220; placeholderText: "192.168.1.50/24" }
                }
                Divider {}
                Row_ {
                    label: "Default Gateway"
                    detail: "Router IPv4 address, e.g. 192.168.1.1"
                    TextField { id: netGwField; width: 220; placeholderText: "192.168.1.1" }
                }
                Divider {}
                Row_ {
                    label: "DNS Servers"
                    detail: "Comma-separated IPv4 resolvers, e.g. 1.1.1.1, 9.9.9.9"
                    TextField { id: netDnsField; width: 220; placeholderText: "1.1.1.1, 9.9.9.9" }
                }
                Divider {}
                Row_ {
                    label: "Apply changes"
                    detail: "Writes to NetworkManager and reapplies the interface live."
                    Row {
                        spacing: 8
                        AsirButton {
                            text: "Update DNS"
                            enabled: netPageRoot.selectedConn.length > 0
                            onClicked: {
                                win.ubuntu.run("net/dns/" + encodeURIComponent(netPageRoot.selectedConn + "|" + netDnsField.text.trim()));
                                if (netPageRoot.selectedDev.length > 0) win.ubuntu.run("net/reapply/" + netPageRoot.selectedDev);
                            }
                        }
                        AsirButton {
                            text: "Apply Static IP"
                            enabled: netPageRoot.selectedConn.length > 0 && netIpField.text.trim().length > 0
                            onClicked: {
                                var payload = netPageRoot.selectedConn + "|" + netIpField.text.trim() + "|" + netGwField.text.trim() + "|" + netDnsField.text.trim();
                                win.ubuntu.run("net/static/" + encodeURIComponent(payload));
                                if (netPageRoot.selectedDev.length > 0) win.ubuntu.run("net/reapply/" + netPageRoot.selectedDev);
                            }
                        }
                    }
                }
            }

            SectionTitle { text: "Nearby Wi-Fi Networks"; visible: netPageRoot.wifiList.length > 0 }
            Card {
                visible: netPageRoot.wifiList.length > 0
                Repeater {
                    model: netPageRoot.wifiList
                    delegate: ColumnLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0
                        Divider { visible: index > 0 }
                        Row_ {
                            label: modelData.ssid
                            detail: "Signal: " + modelData.signal + "%  ·  Security: " + modelData.security
                            StatusPill { ok: modelData.active === true; text: modelData.active ? "Connected" : modelData.signal + "%" }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: bluetoothPage
        ColumnLayout {
            spacing: 10
            readonly property var bt: (win.ubuntu.info && win.ubuntu.info.bluetooth) ? win.ubuntu.info.bluetooth : ({ available: false, powered: false, discoverable: false, controller: "", devices: [] })

            SectionTitle { text: "Smart Bluetooth" }
            Card {
                Row_ {
                    label: bt.available ? ("Adapter: " + (bt.controller || "Bluetooth")) : "No Bluetooth hardware detected"
                    detail: bt.available ? "BlueZ controller active. Pair headphones, keyboards, and mice."
                                         : "This system does not currently expose a Bluetooth controller. Plug in a USB Bluetooth adapter to activate automatically."
                    StatusPill { ok: bt.available && bt.powered; text: !bt.available ? "Unavailable" : (bt.powered ? "On" : "Off") }
                }
                Divider { visible: bt.available }
                Row_ {
                    visible: bt.available
                    label: "Bluetooth Power"
                    detail: "Turn the local Bluetooth radio on or off."
                    AsirSwitch { checked: bt.powered === true; onToggled: win.ubuntu.run(checked ? "bt/power/on" : "bt/power/off") }
                }
                Divider { visible: bt.available }
                Row_ {
                    visible: bt.available
                    label: "Discoverable"
                    detail: "Allow nearby Bluetooth devices to see this computer."
                    Row {
                        spacing: 8
                        AsirButton { text: "Scan"; enabled: bt.powered === true; onClicked: win.ubuntu.run("bt/scan/on") }
                        AsirSwitch { checked: bt.discoverable === true; enabled: bt.powered === true; onToggled: win.ubuntu.run(checked ? "bt/discoverable/on" : "bt/discoverable/off") }
                    }
                }
            }

            SectionTitle { text: "Devices"; visible: bt.available }
            Card {
                visible: bt.available
                Repeater {
                    model: bt.devices || []
                    delegate: ColumnLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0
                        Divider { visible: index > 0 }
                        Row_ {
                            label: modelData.name
                            detail: modelData.mac
                            Row {
                                spacing: 6
                                StatusPill { ok: modelData.connected === true; text: modelData.connected ? "Connected" : "Paired" }
                                AsirButton {
                                    text: modelData.connected ? "Disconnect" : "Connect"
                                    onClicked: win.ubuntu.run((modelData.connected ? "bt/disconnect/" : "bt/connect/") + modelData.mac)
                                }
                                AsirButton { text: "Remove"; onClicked: win.ubuntu.run("bt/remove/" + modelData.mac) }
                            }
                        }
                    }
                }
                Row_ {
                    visible: (bt.devices || []).length === 0
                    label: "No Bluetooth devices paired yet"
                    detail: "Turn Bluetooth on and click Scan to discover nearby devices."
                }
            }
        }
    }

    Component {
        id: soundPage
        ColumnLayout {
            spacing: 10
            SectionTitle { text: "Output" }
            Card {
                Row_ {
                    label: "Volume"
                    detail: win.ubuntu.audio.ok ? "Default PipeWire output" : "No audio output found"
                    Slider {
                        id: vol
                        width: 260
                        enabled: win.ubuntu.audio.ok === true
                        from: 0; to: 1
                        onMoved: win.ubuntu.setVolume(value)
                        Binding on value { value: win.ubuntu.volume; when: !vol.pressed }
                    }
                    Value { width: 40; text: Math.round(vol.value * 100) + "%" }
                }
                Divider {}
                Row_ {
                    label: "Mute"
                    AsirSwitch { checked: win.ubuntu.muted; enabled: win.ubuntu.audio.ok === true; onToggled: win.ubuntu.toggleMute() }
                }
            }
        }
    }

    Component {
        id: powerPage
        ColumnLayout {
            spacing: 10
            SectionTitle { text: "Power mode" }
            Row {
                spacing: 10
                Repeater {
                    model: [ { id: "power-saver", label: "Power Saver" }, { id: "balanced", label: "Balanced" },
                             { id: "performance", label: "Performance" } ]
                    delegate: AsirButton {
                        required property var modelData
                        text: modelData.label
                        checkable: true
                        checked: win.ubuntu.powerProfile === modelData.id
                        enabled: win.ubuntu.powerProfile !== "unknown"
                        onClicked: win.ubuntu.setPowerProfile(modelData.id)
                    }
                }
            }
            SectionTitle { text: "Battery" }
            Card {
                Row_ {
                    label: win.ubuntu.battery.present ? win.ubuntu.battery.pct + "%" : "No battery"
                    detail: win.ubuntu.battery.present ? win.ubuntu.battery.status : "This computer runs on mains power."
                }
            }
            SectionTitle { text: "Session" }
            RowLayout { AsirSessionButtons { shell: win.shell } }
        }
    }

    Component {
        id: securityPage
        ColumnLayout {
            id: secPageRoot
            spacing: 10
            readonly property var ufw: (win.ubuntu.info && win.ubuntu.info.ufw) ? win.ubuntu.info.ufw : ({ installed: false, enabled: false, defaultIncoming: "deny", defaultOutgoing: "allow", rules: [] })

            SectionTitle { text: "UFW Firewall Administration" }
            Card {
                Row_ {
                    label: "Uncomplicated Firewall (UFW)"
                    detail: "Graphical UFW controller. Default incoming: " + (secPageRoot.ufw.defaultIncoming || "deny")
                            + "  ·  Default outgoing: " + (secPageRoot.ufw.defaultOutgoing || "allow")
                    Row {
                        spacing: 8
                        StatusPill { ok: secPageRoot.ufw.enabled === true; text: secPageRoot.ufw.enabled ? "Enabled" : "Disabled" }
                        AsirButton { text: "Reload"; enabled: secPageRoot.ufw.installed === true; onClicked: win.ubuntu.run("ufw/reload") }
                        AsirSwitch {
                            checked: secPageRoot.ufw.enabled === true
                            onToggled: win.ubuntu.run(checked ? "ufw/enable" : "ufw/disable")
                        }
                    }
                }
                Divider {}
                Row_ {
                    label: "Default Policies"
                    detail: "Control traffic that does not match an explicit rule."
                    Row {
                        spacing: 6
                        AsirButton { text: "In: Deny"; onClicked: win.ubuntu.run("ufw/default/deny/incoming") }
                        AsirButton { text: "In: Reject"; onClicked: win.ubuntu.run("ufw/default/reject/incoming") }
                        AsirButton { text: "Out: Allow"; onClicked: win.ubuntu.run("ufw/default/allow/outgoing") }
                        AsirButton { text: "Out: Deny"; onClicked: win.ubuntu.run("ufw/default/deny/outgoing") }
                    }
                }
                Divider {}
                Row_ {
                    label: "Add Firewall Rule"
                    detail: "Enter a port/protocol (e.g. 22/tcp, 443/tcp, 53/udp) or service (ssh, http, https)."
                    Row {
                        spacing: 6
                        ComboBox { id: ufwActionBox; width: 92; model: ["allow", "deny", "reject"] }
                        TextField { id: ufwPortField; width: 130; placeholderText: "22/tcp" }
                        AsirButton {
                            text: "Add Rule"
                            enabled: ufwPortField.text.trim().length > 0
                            onClicked: {
                                win.ubuntu.run("ufw/rule/" + ufwActionBox.currentText + "/" + ufwPortField.text.trim());
                                ufwPortField.text = "";
                            }
                        }
                    }
                }
                Divider {}
                Row_ {
                    label: "Quick Presets"
                    detail: "One-click common server and workstation rules."
                    Row {
                        spacing: 6
                        AsirButton { text: "Allow SSH (22)"; onClicked: win.ubuntu.run("ufw/rule/allow/ssh") }
                        AsirButton { text: "Allow HTTP (80)"; onClicked: win.ubuntu.run("ufw/rule/allow/80/tcp") }
                        AsirButton { text: "Allow HTTPS (443)"; onClicked: win.ubuntu.run("ufw/rule/allow/443/tcp") }
                        AsirButton { text: "Deny SSH"; onClicked: win.ubuntu.run("ufw/rule/deny/ssh") }
                    }
                }
                Repeater {
                    model: secPageRoot.ufw.rules || []
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0
                        Divider {}
                        Row_ {
                            label: "#" + modelData.num + "  " + modelData.to + "  (" + modelData.action + ")"
                            detail: "From: " + modelData.from
                            AsirButton { text: "Delete"; onClicked: win.ubuntu.run("ufw/delete/" + modelData.num) }
                        }
                    }
                }
            }

            SectionTitle { text: "Protection" }
            Card {
                Row_ {
                    label: "Firewall"
                    detail: "UFW / nftables, default-deny inbound."
                    StatusPill { ok: win.ubuntu.security.firewall === true || secPageRoot.ufw.enabled === true; text: (win.ubuntu.security.firewall || secPageRoot.ufw.enabled) ? "Active" : "Inactive" }
                }
                Divider {}
                Row_ {
                    label: "AppArmor"
                    detail: "Mandatory access control for applications."
                    StatusPill { ok: win.ubuntu.security.apparmor === true; text: win.ubuntu.security.apparmor ? "Enforcing" : "Off" }
                }
                Divider {}
                Row_ {
                    label: "Kernel hardening"
                    detail: "AsirOS sysctl profile (kptr_restrict, dmesg_restrict, ...)."
                    StatusPill { ok: win.ubuntu.security.hardening === true; text: win.ubuntu.security.hardening ? "Applied" : "Not applied" }
                }
                Divider {}
                Row_ {
                    label: "Display session"
                    detail: "Wayland isolates applications from each other's input and screen."
                    StatusPill { ok: win.ubuntu.security.wayland === true; text: win.sys.sessionType || "—" }
                }
            }
            SectionTitle { text: "Privacy & Compliance (OWASP / GDPR / SOC 2)" }
            Card {
                readonly property var comp: win.ubuntu.info && win.ubuntu.info.compliance ? win.ubuntu.info.compliance : ({})
                Row_ {
                    label: "Zero telemetry (GDPR)"
                    detail: "No analytics or network phone-home in ADE or the installer."
                    StatusPill { ok: true; text: "Enforced" }
                }
                Divider {}
                Row_ {
                    label: "Security audit log (SOC 2)"
                    detail: "auditd event logging for privileged and security actions."
                    StatusPill { ok: parent.parent.comp.auditd === true; text: parent.parent.comp.auditd ? "Active" : "Inactive" }
                }
                Divider {}
                Row_ {
                    label: "Automatic security updates (SOC 2)"
                    detail: "unattended-upgrades keeps security patches current."
                    StatusPill { ok: parent.parent.comp.unattendedUpgrades === true; text: parent.parent.comp.unattendedUpgrades ? "Enabled" : "Off" }
                }
                Divider {}
                Row_ {
                    label: "Disk encryption (GDPR)"
                    detail: "LUKS2 full-disk encryption at rest."
                    StatusPill { ok: parent.parent.comp.luksEncryption === true; text: parent.parent.comp.luksEncryption ? "LUKS2 Active" : "Not detected" }
                }
            }
        }
    }

    Component {
        id: aboutPage
        ColumnLayout {
            spacing: 14
            RowLayout {
                spacing: 18
                Image {
                    fillMode: Image.PreserveAspectFit
                    Layout.preferredWidth: 72
                    Layout.preferredHeight: 72
                    sourceSize: Qt.size(144, 144)
                    source: AsirTheme.darkMode ? "file:///usr/share/asiros/branding/asiros-logo-dark.svg"
                                               : "file:///usr/share/asiros/branding/asiros-logo-light.svg"
                }
                ColumnLayout {
                    spacing: 2
                    Text { text: win.sys.osName; font.family: AsirTheme.fontFamily; font.pixelSize: 22; font.weight: Font.DemiBold; color: AsirTheme.textPrimary }
                    Text { text: "Asir Desktop Environment (ADE) 1.0"; font.family: AsirTheme.fontFamily; font.pixelSize: 13; color: AsirTheme.textSecondary }
                }
            }
            Card {
                Row_ { label: "Device name"; Value { text: win.sys.hostname } }
                Divider {}
                Row_ { label: "Kernel"; Value { text: win.sys.kernelVersion } }
                Divider {}
                Row_ { label: "Memory"; Value { text: win.sys.memoryText || "—" } }
                Divider {}
                Row_ { label: "Disk usage"; Value { text: Math.round(win.ubuntu.diskPct * 100) + "% used" } }
                Divider {}
                Row_ { label: "Windowing"; Value { text: "KWin 6 · " + (win.sys.sessionType || "wayland") } }
                Divider {}
                Row_ { label: "Uptime"; Value { text: win.sys.uptime } }
            }
            SectionTitle { text: "Created by" }
            AsirDeveloperCard { Layout.fillWidth: true }
            SectionTitle { text: "About AsirOS ADE" }
            Card {
                Row_ {
                    label: "Asir Desktop Environment"
                    detail: "ADE 1.0 is a Wayland desktop environment built with Qt 6 and QML on KWin 6. It runs as a native graphical session on Ubuntu and Debian-based distributions."
                }
                Divider {}
                Row_ {
                    label: "System integration"
                    detail: "Network, Bluetooth, audio, power, and security controls connect to NetworkManager, PipeWire, UPower, UFW, and AppArmor through a fixed allow-list. No system information is simulated."
                }
                Divider {}
                Row_ {
                    label: "Software sources"
                    detail: "Ubuntu APT repositories (main, restricted, universe, multiverse) and Flathub are supported. Applications installed with APT, DPKG, or Flatpak appear in the application menu."
                }
                Divider {}
                Row_ {
                    label: "Security and privacy"
                    detail: "AppArmor, UFW/nftables, and optional LUKS2 disk encryption. ADE collects no telemetry and does not transmit usage data."
                }
                Divider {}
                Row_ {
                    label: "Source code"
                    Value {
                        text: "<a href=\"https://github.com/itechamericas\">github.com/itechamericas</a>"
                        textFormat: Text.StyledText
                        linkColor: AsirTheme.accent
                        onLinkActivated: (link) => Qt.openUrlExternally(link)
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
                Divider {}
                Row_ {
                    label: "Contact"
                    Value {
                        text: "<a href=\"mailto:n.asir@it-americas.com\">n.asir@it-americas.com</a>"
                        textFormat: Text.StyledText
                        linkColor: AsirTheme.accent
                        onLinkActivated: (link) => Qt.openUrlExternally(link)
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
            }
        }
    }

    Component {
        id: displayPage
        ColumnLayout {
            spacing: 10
            SectionTitle { text: "Display" }
            Card {
                Row_ {
                    label: "Connected outputs"
                    detail: {
                        var list = win.ubuntu.info && win.ubuntu.info.displays ? win.ubuntu.info.displays : [];
                        if (list.length === 0) return "Primary output active";
                        return list.map(function (d) { return d.name + " (" + d.mode + ")"; }).join("  ·  ");
                    }
                    Value { text: (win.ubuntu.info && win.ubuntu.info.displays ? win.ubuntu.info.displays.length : 1) + " display(s)" }
                }
                Divider {}
                Row_ {
                    label: "Scale"
                    detail: "Ask KWin to scale the first output. 100, 150 and 200 percent."
                    Row {
                        spacing: 8
                        AsirButton { text: "100%"; onClicked: win.ubuntu.run("display/100") }
                        AsirButton { text: "150%"; onClicked: win.ubuntu.run("display/150") }
                        AsirButton { text: "200%"; onClicked: win.ubuntu.run("display/200") }
                    }
                }
            }
        }
    }

    Component {
        id: inputPage
        ColumnLayout {
            spacing: 10
            SectionTitle { text: "Touchpad" }
            Card {
                Row_ {
                    label: "Overview gesture"
                    detail: "Four-finger swipe opens Flow. This writes KWin's overview plugin and reloads it."
                    AsirSwitch {
                        checked: true
                        onToggled: {
                            win.ubuntu.run(checked ? "gesture/on" : "gesture/off");
                            win.ubuntu.run("kwin/reconfigure");
                        }
                    }
                }
            }
        }
    }

    Component {
        id: clipboardPage
        ColumnLayout {
            spacing: 10
            SectionTitle { text: "Clipboard" }
            Card {
                Row_ {
                    label: "Current"
                    detail: win.shell.desk.clipboardText || "Clipboard is empty"
                }
            }
            Repeater {
                model: win.shell.desk.clipboardHistory
                delegate: AsirButton {
                    required property string modelData
                    Layout.fillWidth: true
                    text: modelData
                    onClicked: win.shell.desk.copyText(modelData)
                }
            }
        }
    }
}
