// AsirOS 1.0 — Fusion Quick Settings & Command Center:
// Real Linux controls for Wi-Fi, Bluetooth, Fusion Theme, Easy Mode, Night Light,
// Power Mode, Asir Snap tiling layouts, Volume, Brightness, Asir Protect status, and Session.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

AsirGlass {
    id: cc
    required property var shell
    readonly property var ubuntu: shell.ubuntu
    radius: 20
    strong: true
    height: col.implicitHeight + 36

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    component Tile: Rectangle {
        id: tile
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool on: false
        signal toggled()
        Layout.fillWidth: true
        Layout.preferredHeight: AsirTheme.easyMode ? 64 : 58
        radius: 14
        color: on ? AsirTheme.accent : tileArea.containsMouse ? AsirTheme.surfaceHover : AsirTheme.glassFillSubtle
        border.width: on ? 0 : 1
        border.color: AsirTheme.glassBorderSubtle
        Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 10
            spacing: 10
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 16
                color: tile.on ? Qt.rgba(1, 1, 1, 0.22) : AsirTheme.glassFill
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 16; height: 16
                    isMask: true
                    Kirigami.Theme.inherit: false
                    Kirigami.Theme.textColor: tile.on ? AsirTheme.textOnAccent : AsirTheme.textPrimary
                    color: tile.on ? AsirTheme.textOnAccent : AsirTheme.textPrimary
                    source: tile.icon
                    onColorChanged: { var s = source; source = ""; source = s; }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: tile.title
                    elide: Text.ElideRight
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: tile.on ? AsirTheme.textOnAccent : AsirTheme.textPrimary
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: tile.subtitle
                    elide: Text.ElideRight
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 11
                    color: tile.on ? Qt.rgba(1, 1, 1, 0.85) : AsirTheme.textMuted
                }
            }
        }
        MouseArea {
            id: tileArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.toggled()
        }
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 18
        spacing: 12

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                Layout.preferredWidth: 38
                Layout.preferredHeight: 38
                radius: 19
                gradient: Gradient {
                    GradientStop { position: 0.0; color: AsirTheme.accentHover }
                    GradientStop { position: 1.0; color: AsirTheme.accent }
                }
                Text {
                    anchors.centerIn: parent
                    text: cc.shell.sys.userName.charAt(0).toUpperCase()
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    color: AsirTheme.textOnAccent
                }
            }
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Text {
                    text: cc.shell.sys.userName
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: cc.shell.sys.hostname + "  ·  up " + cc.shell.sys.uptime
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 11
                    color: AsirTheme.textMuted
                }
            }
            AsirBarButton {
                iconName: "configure-symbolic"
                tip: "Asir Settings"
                onClicked: cc.shell.openSettings("appearance")
            }
        }

        // Quick toggles
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            Tile {
                visible: cc.ubuntu.net.wifiDevice === true
                icon: cc.ubuntu.net.wifi ? "network-wireless-symbolic" : "network-wireless-disconnected-symbolic"
                title: "Wi-Fi"
                subtitle: !cc.ubuntu.net.wifi ? "Off"
                        : cc.ubuntu.net.type && cc.ubuntu.net.type.indexOf("wireless") !== -1 ? cc.ubuntu.net.connection : "On"
                on: cc.ubuntu.net.wifi === true
                onToggled: cc.ubuntu.setWifi(!cc.ubuntu.net.wifi)
            }
            Tile {
                icon: "preferences-desktop-theme-global-symbolic"
                title: "Atmosphere"
                subtitle: AsirTheme.themeName
                on: true
                onToggled: AsirTheme.cycleTheme()
            }
            Tile {
                readonly property var btInfo: (cc.ubuntu.info && cc.ubuntu.info.bluetooth) ? cc.ubuntu.info.bluetooth : ({ available: false, powered: false })
                visible: btInfo.available === true
                icon: "preferences-system-bluetooth"
                title: "Bluetooth"
                subtitle: btInfo.powered ? "On" : "Off"
                on: btInfo.powered === true
                onToggled: cc.ubuntu.run(btInfo.powered ? "bt/power/off" : "bt/power/on")
            }
            Tile {
                icon: "preferences-desktop-accessibility-symbolic"
                title: "Easy Mode"
                subtitle: AsirTheme.easyMode ? "Large labels on" : "Standard UI"
                on: AsirTheme.easyMode
                onToggled: AsirTheme.easyMode = !AsirTheme.easyMode
            }
            Tile {
                icon: "redshift-status-on-symbolic"
                title: "Night Light"
                subtitle: AsirTheme.nightLight ? "Warm screen" : "Off"
                on: AsirTheme.nightLight
                onToggled: AsirTheme.nightLight = !AsirTheme.nightLight
            }
            Tile {
                readonly property var modes: ["balanced", "performance", "power-saver"]
                readonly property var names: ({ "balanced": "Balanced", "performance": "Performance", "power-saver": "Power Saver" })
                icon: cc.ubuntu.powerProfile === "performance" ? "battery-profile-performance-symbolic"
                    : cc.ubuntu.powerProfile === "power-saver" ? "battery-profile-powersave-symbolic"
                    : "battery-profile-balanced-symbolic"
                title: "Power Mode"
                subtitle: names[cc.ubuntu.powerProfile] || "Unavailable"
                on: cc.ubuntu.powerProfile === "performance"
                onToggled: {
                    var i = modes.indexOf(cc.ubuntu.powerProfile);
                    cc.ubuntu.setPowerProfile(modes[(i + 1) % modes.length]);
                }
            }
            Tile {
                icon: "notifications-disabled-symbolic"
                title: "Focus"
                subtitle: AsirTheme.focusMode ? "Notifications held" : "Off"
                on: AsirTheme.focusMode
                onToggled: AsirTheme.focusMode = !AsirTheme.focusMode
            }
            Tile {
                icon: "camera-photo-symbolic"
                title: "Screenshot"
                subtitle: "Capture screen"
                on: false
                onToggled: cc.ubuntu.run("shot/full")
            }
        }

        // Asir Snap — intelligent tiling strip
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: snapCol.implicitHeight + 16
            radius: 14
            color: AsirTheme.glassFillSubtle
            border.width: 1
            border.color: AsirTheme.glassBorderSubtle

            ColumnLayout {
                id: snapCol
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                Text {
                    text: "Asir Snap — Window Layouts"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: AsirTheme.textMuted
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [
                            { key: "left",      label: "Left",      rx: 0.0, ry: 0.0, rw: 0.5, rh: 1.0 },
                            { key: "right",     label: "Right",     rx: 0.5, ry: 0.0, rw: 0.5, rh: 1.0 },
                            { key: "top-left",  label: "Top L",     rx: 0.0, ry: 0.0, rw: 0.5, rh: 0.5 },
                            { key: "top-right", label: "Top R",     rx: 0.5, ry: 0.0, rw: 0.5, rh: 0.5 },
                            { key: "maximize",  label: "Full",      rx: 0.0, ry: 0.0, rw: 1.0, rh: 1.0 }
                        ]
                        delegate: Rectangle {
                            id: snapBtn
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 48
                            radius: 10
                            color: snapMouse.pressed ? AsirTheme.accentSoft
                                 : snapMouse.containsMouse ? AsirTheme.surfaceHover : AsirTheme.surface
                            border.width: 1
                            border.color: snapMouse.containsMouse ? AsirTheme.accent : AsirTheme.border
                            Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }

                            Column {
                                anchors.centerIn: parent
                                spacing: 4
                                // Miniature screen frame with highlighted snap zone
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 26; height: 16; radius: 3
                                    color: "transparent"
                                    border.width: 1.2
                                    border.color: snapMouse.containsMouse ? AsirTheme.accent : AsirTheme.textMuted
                                    Rectangle {
                                        x: 2 + Math.round(snapBtn.modelData.rx * 22)
                                        y: 2 + Math.round(snapBtn.modelData.ry * 12)
                                        width: Math.max(4, Math.round(snapBtn.modelData.rw * 22) - (snapBtn.modelData.rw < 1.0 ? 1 : 0))
                                        height: Math.max(4, Math.round(snapBtn.modelData.rh * 12) - (snapBtn.modelData.rh < 1.0 ? 1 : 0))
                                        radius: 1.5
                                        color: snapMouse.containsMouse ? AsirTheme.accent : AsirTheme.textPrimary
                                        opacity: snapMouse.containsMouse ? 0.95 : 0.72
                                    }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: snapBtn.modelData.label
                                    font.family: AsirTheme.fontFamily
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    color: snapMouse.containsMouse ? AsirTheme.accent : AsirTheme.textSecondary
                                }
                            }
                            MouseArea {
                                id: snapMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    cc.shell.closePopups();
                                    cc.ubuntu.tileWindow(snapBtn.modelData.key);
                                }
                            }
                        }
                    }
                }
            }
        }

        // Volume (PipeWire via wpctl)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            AsirBarButton {
                iconName: !cc.ubuntu.audio.ok || cc.ubuntu.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                tip: cc.ubuntu.muted ? "Unmute" : "Mute"
                enabled: cc.ubuntu.audio.ok === true
                onClicked: cc.ubuntu.toggleMute()
            }
            AsirSlider {
                id: volume
                Layout.fillWidth: true
                enabled: cc.ubuntu.audio.ok === true
                from: 0
                to: 1
                onMoved: cc.ubuntu.setVolume(value)
                Binding on value { value: cc.ubuntu.volume; when: !volume.pressed }
            }
            Text {
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                text: !cc.ubuntu.audio.ok ? "—" : Math.round(volume.value * 100) + "%"
                font.family: AsirTheme.fontFamily
                font.pixelSize: 12
                font.features: { "tnum": 1 }
                color: AsirTheme.textSecondary
            }
        }

        // Display Brightness (shown only when real /sys/class/backlight hardware exists)
        RowLayout {
            readonly property var br: (cc.ubuntu.info && cc.ubuntu.info.brightness) ? cc.ubuntu.info.brightness : ({ present: false, pct: 100 })
            visible: br.present === true
            Layout.fillWidth: true
            spacing: 10
            AsirBarButton { iconName: "brightness-high-symbolic"; tip: "Display Brightness"; enabled: false }
            AsirSlider {
                id: brightnessSlider
                Layout.fillWidth: true
                from: 5
                to: 100
                stepSize: 5
                value: parent.br.pct
                onMoved: cc.ubuntu.run("brightness/" + Math.round(value))
            }
            Text {
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                text: Math.round(brightnessSlider.value) + "%"
                font.family: AsirTheme.fontFamily
                font.pixelSize: 12
                font.features: { "tnum": 1 }
                color: AsirTheme.textSecondary
            }
        }

        // Live Linux System & Asir Protect Status
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: statusCol.implicitHeight + 18
            radius: 14
            color: AsirTheme.glassFillSubtle
            border.width: 1
            border.color: AsirTheme.glassBorderSubtle

            ColumnLayout {
                id: statusCol
                anchors.fill: parent
                anchors.margins: 9
                spacing: 7

                component StatusRow: RowLayout {
                    property string icon: ""
                    property string label: ""
                    property string value: ""
                    property color tint: AsirTheme.textPrimary
                    Layout.fillWidth: true
                    spacing: 10
                    Kirigami.Icon {
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        isMask: true
                        Kirigami.Theme.inherit: false
                        Kirigami.Theme.textColor: parent.tint
                        color: parent.tint
                        source: parent.icon
                        onColorChanged: { var s = source; source = ""; source = s; }
                    }
                    Text {
                        text: parent.label
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 12
                        color: AsirTheme.textSecondary
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideLeft
                        text: parent.value
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: AsirTheme.textPrimary
                    }
                }

                StatusRow {
                    icon: cc.ubuntu.net.state === "connected" ? "network-wired-symbolic" : "network-offline-symbolic"
                    label: "Network"
                    value: cc.ubuntu.net.state === "connected" ? cc.ubuntu.net.connection + "  ·  " + cc.shell.sys.ipAddress
                                                               : (cc.ubuntu.net.state || "unknown")
                }
                StatusRow {
                    readonly property bool ok: cc.ubuntu.security.firewall === true && cc.ubuntu.security.apparmor === true
                    icon: ok ? "security-high-symbolic" : "security-low-symbolic"
                    tint: ok ? AsirTheme.success : AsirTheme.warning
                    label: "Asir Protect"
                    value: (cc.ubuntu.security.firewall ? "Firewall on" : "Firewall off") + "  ·  "
                           + (cc.ubuntu.security.apparmor ? "AppArmor on" : "AppArmor off")
                }
                StatusRow {
                    visible: cc.ubuntu.battery.present === true
                    icon: "battery-good-symbolic"
                    label: "Battery"
                    value: cc.ubuntu.battery.pct + "%  ·  " + cc.ubuntu.battery.status
                }
            }
        }

        // Session
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            AsirSessionButtons { shell: cc.shell }
        }
    }
}
