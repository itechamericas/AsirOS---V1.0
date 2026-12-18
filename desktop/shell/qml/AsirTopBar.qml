// AsirOS 1.0 — Fusion Top Bar: Asir Start, Asir Spaces (task-oriented virtual desktops),
// Asir Snap quick trigger, Clock & Calendar, Notifications, System Tray & Command Center.
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.layershell 1.0 as LayerShell
import org.kde.kirigami as Kirigami
import AsirDesign 1.0
import AsirOS 1.0

Window {
    id: bar
    required property var shell
    readonly property var ubuntu: shell.ubuntu
    readonly property var sys: shell.sys

    readonly property var spaceNames: ["Work", "Dev", "Learn", "Personal"]

    transientParent: null
    LayerShell.Window.scope: "asiros-topbar"
    LayerShell.Window.layer: LayerShell.Window.LayerTop
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorLeft
                               | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: shell.topBarHeight
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone

    visible: true
    width: shell.width
    height: shell.topBarHeight
    color: "transparent"
    title: "AsirOS Top Bar"

    function updateBlur() {
        WindowEffects.setBlur(bar, Qt.rect(panel.x, panel.y, panel.width, panel.height), panel.radius,
                              AsirTheme.blurEnabled);
    }
    onWidthChanged: updateBlur()
    onVisibleChanged: if (visible) updateBlur()
    Connections { target: AsirTheme; function onBlurEnabledChanged() { bar.updateBlur(); } }

    AsirGlass {
        id: panel
        anchors.fill: parent
        anchors.topMargin: 5
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.bottomMargin: 3
        radius: 12
        elevated: false

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 4

            // AsirOS Application Menu
            AsirBarButton {
                active: bar.shell.launcherOpen
                onClicked: bar.shell.togglePopup("launcher")
                tip: "Asir Application Menu"
                contentItem: Row {
                    spacing: 8
                    Image {
                        fillMode: Image.PreserveAspectFit
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18; height: 18
                        sourceSize: Qt.size(36, 36)
                        source: AsirTheme.darkMode ? "file:///usr/share/asiros/branding/asiros-logo-dark.svg"
                                                   : "file:///usr/share/asiros/branding/asiros-logo-light.svg"
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "AsirOS"
                        font.family: AsirTheme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: AsirTheme.textPrimary
                    }
                }
            }

            // Asir Spaces: task-oriented virtual desktops (backed by KWin over D-Bus)
            Row {
                Layout.leftMargin: 6
                spacing: 4
                Repeater {
                    model: Math.max(1, Math.min(bar.ubuntu.desktops, 4))
                    delegate: Rectangle {
                        required property int index
                        readonly property bool current: bar.ubuntu.desktop === index + 1
                        readonly property string spaceLabel: index < bar.spaceNames.length ? bar.spaceNames[index] : ("Space " + (index + 1))
                        height: 24
                        width: current ? (spaceText.implicitWidth + 18) : (AsirTheme.easyMode ? (spaceText.implicitWidth + 16) : 26)
                        radius: 12
                        anchors.verticalCenter: parent.verticalCenter
                        color: current ? AsirTheme.accent
                             : wsArea.containsMouse ? AsirTheme.glassFillSubtle : "transparent"
                        border.width: current ? 0 : 1
                        border.color: AsirTheme.glassBorderSubtle
                        Behavior on width { NumberAnimation { duration: AsirTheme.durationNormal; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }

                        Text {
                            id: spaceText
                            anchors.centerIn: parent
                            text: (current || AsirTheme.easyMode) ? parent.spaceLabel : String(index + 1)
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 11
                            font.weight: current ? Font.DemiBold : Font.Medium
                            color: current ? AsirTheme.textOnAccent : AsirTheme.textSecondary
                        }

                        MouseArea {
                            id: wsArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.ubuntu.setDesktop(index + 1)
                        }
                    }
                }
            }

            AsirBarButton {
                Layout.leftMargin: 2
                tip: "Asir Spaces Overview (Meta+W)"
                iconName: "view-app-grid-symbolic"
                onClicked: { bar.shell.closePopups(); bar.ubuntu.toggleOverview(); }
            }

            // Quick Asir Snap split trigger
            AsirBarButton {
                tip: "Asir Snap — Tile active window left"
                iconName: "view-split-left-right"
                onClicked: { bar.shell.closePopups(); bar.ubuntu.tileWindow("left"); }
            }

            // Easy Mode badge when active
            Rectangle {
                visible: AsirTheme.easyMode
                Layout.leftMargin: 4
                height: 22
                width: easyLbl.implicitWidth + 14
                radius: 11
                color: AsirTheme.accentSoft
                border.width: 1
                border.color: AsirTheme.accent
                Text {
                    id: easyLbl
                    anchors.centerIn: parent
                    text: "Easy Mode"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: AsirTheme.accent
                }
            }

            Item { Layout.fillWidth: true }

            // Clock & Calendar
            AsirBarButton {
                active: bar.shell.calendarOpen
                onClicked: bar.shell.togglePopup("calendar")
                contentItem: Text {
                    text: Qt.formatDateTime(bar.shell.now, "ddd d MMM   HH:mm")
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                    color: AsirTheme.textPrimary
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Item { Layout.fillWidth: true }

            // Notification center
            AsirBarButton {
                active: bar.shell.notificationsOpen
                onClicked: bar.shell.togglePopup("notifications")
                tip: AsirTheme.doNotDisturb ? "Notifications (Do Not Disturb)" : "Notifications"
                iconName: AsirTheme.doNotDisturb ? "notifications-disabled-symbolic" : "notifications-symbolic"
            }

            // System Tray & Quick Settings
            AsirBarButton {
                active: bar.shell.controlOpen
                onClicked: bar.shell.togglePopup("control")
                tip: "Quick Settings & System Tray"
                contentItem: Row {
                    spacing: 11
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16; height: 16
                        isMask: true
                        color: bar.ubuntu.security.firewall && bar.ubuntu.security.apparmor
                               ? AsirTheme.success : AsirTheme.warning
                        source: bar.ubuntu.security.firewall && bar.ubuntu.security.apparmor
                                ? "security-high-symbolic" : "security-low-symbolic"
                    }
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16; height: 16
                        isMask: true
                        color: AsirTheme.textPrimary
                        source: {
                            var n = bar.ubuntu.net;
                            if (n.state !== "connected") return "network-offline-symbolic";
                            return n.type && n.type.indexOf("wireless") !== -1
                                   ? "network-wireless-symbolic" : "network-wired-symbolic";
                        }
                    }
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16; height: 16
                        isMask: true
                        color: AsirTheme.textPrimary
                        source: !bar.ubuntu.audio.ok || bar.ubuntu.muted ? "audio-volume-muted-symbolic"
                              : bar.ubuntu.volume > 0.66 ? "audio-volume-high-symbolic"
                              : bar.ubuntu.volume > 0.33 ? "audio-volume-medium-symbolic"
                              : "audio-volume-low-symbolic"
                    }
                    Row {
                        visible: bar.ubuntu.battery.present === true
                        spacing: 4
                        anchors.verticalCenter: parent.verticalCenter
                        Kirigami.Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16; height: 16
                            isMask: true
                            color: AsirTheme.textPrimary
                            source: {
                                var b = bar.ubuntu.battery;
                                var level = b.pct >= 90 ? "100" : b.pct >= 70 ? "080" : b.pct >= 50 ? "060"
                                          : b.pct >= 30 ? "040" : b.pct >= 10 ? "020" : "000";
                                return "battery-" + level + (b.status === "Charging" ? "-charging" : "");
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: bar.ubuntu.battery.pct + "%"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 12
                            color: AsirTheme.textPrimary
                        }
                    }
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16; height: 16
                        isMask: true
                        color: AsirTheme.textPrimary
                        source: "system-shutdown-symbolic"
                    }
                }
            }
        }
    }
}
