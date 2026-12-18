// AsirOS 1.0 — modern lock screen for the live session.
//
// The live account has no password, so KDE's screen locker (which asks for one) could never be
// unlocked there; asiros-system refuses power/lock on the live medium for that reason. In the live
// session Lock shows this screen instead: it covers every window (overlay layer, all keyboard
// input) and a click or any key unlocks it, with no password. Installed systems never use it:
// their Lock goes to KDE's locker and the user's password.
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.layershell 1.0 as LayerShell
import AsirDesign 1.0

Window {
    id: lock
    required property var shell

    transientParent: null
    LayerShell.Window.scope: "asiros-live-lock"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom
                               | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityExclusive
    flags: Qt.FramelessWindowHint
    visible: shell.liveLockOpen
    width: shell.width
    height: shell.height
    color: AsirTheme.canvas
    title: "AsirOS Lock Screen"

    onVisibleChanged: if (visible) { content.opacity = 0; fadeIn.restart(); keys.forceActiveFocus(); }

    function unlock() { lock.shell.liveLockOpen = false; }

    AsirWallpaper { anchors.fill: parent }
    Rectangle { anchors.fill: parent; color: "#58050A14" }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: (event) => { event.accepted = true; lock.unlock(); }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: lock.unlock()
    }

    Item {
        id: content
        anchors.fill: parent
        NumberAnimation on opacity { id: fadeIn; from: 0; to: 1; duration: AsirTheme.durationSlow; running: false }

        Image {

            fillMode: Image.PreserveAspectFit
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 72
            Layout.preferredHeight: 72
            sourceSize: Qt.size(144, 144)
            source: "file:///usr/share/asiros/branding/asiros-logo-dark.svg"
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(lock.shell.now, "HH:mm")
            font.family: AsirTheme.fontFamily
            font.pixelSize: 96
            font.weight: Font.Light
            color: "#FFFFFF"
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDate(lock.shell.now, "dddd, MMMM d")
            font.family: AsirTheme.fontFamily
            font.pixelSize: 20
            color: "#E2E8F0"
        // Top-left OS badge
        RowLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 32
            spacing: 10
            Image {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                sourceSize: Qt.size(56, 56)
                source: "file:///usr/share/asiros/branding/asiros-logo-dark.svg"
            }
            Text {
                text: "AsirOS 1.0  ·  Fusion"
                font.family: AsirTheme.fontFamily
                font.pixelSize: 14
                font.weight: Font.Medium
                color: "#E2E8F0"
            }
        }

        // Bottom-left Windows-Server-style large clock & date
        Column {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 56
            anchors.bottomMargin: 56
            spacing: 4

            Text {
                text: Qt.formatTime(lock.shell.now, "HH:mm")
                font.family: AsirTheme.fontFamily
                font.pixelSize: 96
                font.weight: Font.Light
                font.features: { "tnum": 1 }
                color: "#FFFFFF"
            }
            Text {
                text: Qt.formatDate(lock.shell.now, "dddd, MMMM d")
                font.family: AsirTheme.fontFamily
                font.pixelSize: 26
                color: "#E2E8F0"
            }
            Text {
                text: "AsirOS live session  ·  no password needed  ·  Click or press any key to unlock"
                font.family: AsirTheme.fontFamily
                font.pixelSize: 13
                color: "#94A3B8"
                topPadding: 10
            }
        }

        // Bottom-right developer card
        AsirDeveloperCard {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 48
            anchors.bottomMargin: 48
            width: Math.min(parent.width - 120, 480)
            blurb: "Live session preview. Use the installer on the taskbar when you are ready to install."
            onLinkActivated: lock.unlock()
        }
    }
}
