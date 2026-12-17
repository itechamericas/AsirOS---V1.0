// AsirOS 1.0 — ADE pop-ups: launcher, control center, calendar.
// One full-screen, transparent overlay layer surface that exists only while a pop-up is open.
// It takes the keyboard (search, Escape) and closes the pop-up on a click anywhere outside it.
import QtQuick
import QtQuick.Window
import org.kde.layershell 1.0 as LayerShell
import AsirDesign 1.0
import AsirOS 1.0

Window {
    id: host
    required property var shell

    transientParent: null
    LayerShell.Window.scope: "asiros-popups"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom
                               | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityExclusive

    visible: shell.popupOpen
    width: shell.width
    height: shell.height
    color: "transparent"
    title: "AsirOS Pop-ups"

    readonly property Item current: shell.launcherOpen ? launcher
                                  : shell.controlOpen ? control
                                  : shell.calendarOpen ? calendar
                                  : shell.notificationsOpen ? notifications : null

    function updateBlur() {
        if (!current)
            return;
        WindowEffects.setBlur(host, Qt.rect(current.x, current.y, current.width, current.height),
                              current.radius, AsirTheme.blurEnabled);
    }
    onCurrentChanged: Qt.callLater(updateBlur)
    onVisibleChanged: if (visible) Qt.callLater(updateBlur)

    Item {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: host.shell.closePopups()

        // Dim the desktop behind the launcher only; the small pop-ups float on it.
        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: host.shell.launcherOpen ? (AsirTheme.darkMode ? 0.35 : 0.18) : 0
            Behavior on opacity { NumberAnimation { duration: AsirTheme.durationNormal } }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: host.shell.closePopups()
        }

        AsirLauncher {
            id: launcher
            tintColor: host.shell.solidPopups ? host.shell.popupFill : (strong ? AsirTheme.glassFillStrong : AsirTheme.glassFill)
            shell: host.shell
            visible: host.shell.launcherOpen
            width: Math.min(760, host.width - 48)
            height: Math.min(640, host.height - host.shell.topBarHeight - host.shell.dockReserve - 24)
            anchors.horizontalCenter: parent.horizontalCenter
            y: host.shell.topBarHeight + 10
            onHeightChanged: host.updateBlur()
        }

        AsirControlCenter {
            id: control
            tintColor: host.shell.solidPopups ? host.shell.popupFill : (strong ? AsirTheme.glassFillStrong : AsirTheme.glassFill)
            shell: host.shell
            visible: host.shell.controlOpen
            width: 380
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: host.shell.topBarHeight + 6
            onHeightChanged: host.updateBlur()
        }

        AsirCalendar {
            id: calendar
            tintColor: host.shell.solidPopups ? host.shell.popupFill : (strong ? AsirTheme.glassFillStrong : AsirTheme.glassFill)
            shell: host.shell
            visible: host.shell.calendarOpen
            width: 340
            anchors.horizontalCenter: parent.horizontalCenter
            y: host.shell.topBarHeight + 6
            onHeightChanged: host.updateBlur()
        }

        AsirNotifications {
            service: host.shell.notes
            id: notifications
            tintColor: host.shell.solidPopups ? host.shell.popupFill : (strong ? AsirTheme.glassFillStrong : AsirTheme.glassFill)
            visible: host.shell.notificationsOpen
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: host.shell.topBarHeight + 6
            onHeightChanged: host.updateBlur()
            onCloseRequested: host.shell.closePopups()
        }
    }
}
