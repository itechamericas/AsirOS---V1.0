// AsirOS 1.0 — ADE top bar: launcher, workspaces, clock, system status.
// A layer-shell surface on the top edge; its exclusive zone keeps maximized windows below it.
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
        anchors.topMargin: 6
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.bottomMargin: 4
        radius: 12
        elevated: false

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 4

            // AsirOS menu: opens the launcher.
            AsirBarButton {
                active: bar.shell.launcherOpen
                onClicked: bar.shell.togglePopup("launcher")
                tip: "Applications"
                contentItem: Row {
                    spacing: 8
                    Image {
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

            // Workspaces: KWin virtual desktops (real; switched over D-Bus by the bridge).
            Row {
                Layout.leftMargin: 6
                spacing: 4
                Repeater {
                    model: bar.ubuntu.desktops
                    delegate: Rectangle {
                        required property int index
                        readonly property bool current: bar.ubuntu.desktop === index + 1
                        width: current ? 26 : 10
                        height: 10
                        radius: 5
                        anchors.verticalCenter: parent.verticalCenter
                        color: current ? AsirTheme.accent
                             : wsArea.containsMouse ? AsirTheme.textSecondary : AsirTheme.glassBorder
                        Behavior on width { NumberAnimation { duration: AsirTheme.durationNormal; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }
                        MouseArea {
                            id: wsArea
                            anchors.fill: parent
                            anchors.margins: -6
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.ubuntu.setDesktop(index + 1)
                        }
                    }
                }
            }

            AsirBarButton {
                Layout.leftMargin: 4
                tip: "Flow — every workspace (Meta+W)"
                iconName: "view-app-grid-symbolic"
                onClicked: { bar.shell.closePopups(); bar.ubuntu.toggleOverview(); }
            }

            Item { Layout.fillWidth: true }

            // Clock: opens the calendar.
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

            // Notifications: opens the notification center.
            AsirBarButton {
                active: bar.shell.notificationsOpen
                onClicked: bar.shell.togglePopup("notifications")
                tip: AsirTheme.doNotDisturb ? "Notifications (Do Not Disturb)" : "Notifications"
                iconName: AsirTheme.doNotDisturb ? "notifications-disabled-symbolic" : "notifications-symbolic"
            }

            // System status: opens the control center.
            AsirBarButton {
                active: bar.shell.controlOpen
                onClicked: bar.shell.togglePopup("control")
                tip: "Command Center"
                contentItem: Row {
                    spacing: 12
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
