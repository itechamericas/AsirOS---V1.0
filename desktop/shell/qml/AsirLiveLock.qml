// AsirOS 1.0 — lock screen for the live session.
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
    Rectangle { anchors.fill: parent; color: "#8C050810" }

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

    ColumnLayout {
        id: content
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 620)
        spacing: 10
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
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            text: "AsirOS live session  ·  no password needed"
            font.family: AsirTheme.fontFamily
            font.pixelSize: 13
            color: "#CBD5E1"
        }

        AsirDeveloperCard {
            Layout.fillWidth: true
            Layout.topMargin: 28
            blurb: "Thanks for trying AsirOS. Install it from the dock when you are ready."
            onLinkActivated: lock.unlock()
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 22
            text: "Click or press any key to unlock"
            font.family: AsirTheme.fontFamily
            font.pixelSize: 14
            font.weight: Font.Medium
            color: "#FFFFFF"
            SequentialAnimation on opacity {
                running: lock.visible && !AsirTheme.reducedMotion
                loops: Animation.Infinite
                NumberAnimation { from: 1; to: 0.45; duration: 1400; easing.type: Easing.InOutSine }
                NumberAnimation { from: 0.45; to: 1; duration: 1400; easing.type: Easing.InOutSine }
            }
        }
    }
}
