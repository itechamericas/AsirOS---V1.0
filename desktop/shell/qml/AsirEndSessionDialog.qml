// AsirOS 1.0 — end-session dialog (Log Out / Restart / Power Off), modelled on Ubuntu's.
//
// The screen dims, a card in the middle names the action and counts down from 60 seconds; the
// action runs when the count reaches zero or its button is pressed, and Cancel or Escape backs
// out. Power Off also offers Restart, as Ubuntu does. logind and polkit decide whether the user
// may do the action, exactly as for the same command in a terminal.
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.layershell 1.0 as LayerShell
import AsirDesign 1.0

Window {
    id: dlg
    required property var shell

    readonly property string action: shell.endSessionAction    // "" | logout | reboot | poweroff
    property int remaining: 60

    readonly property var copy: ({
        "logout":   { title: "Log Out",   icon: "system-log-out-symbolic",
                      text: function (s) { return dlg.shell.sys.userName + " will be logged out automatically in " + s + "."; },
                      buttons: [{ id: "logout", label: "Log Out" }] },
        "reboot":   { title: "Restart",   icon: "system-reboot-symbolic",
                      text: function (s) { return "The system will restart automatically in " + s + "."; },
                      buttons: [{ id: "reboot", label: "Restart" }] },
        "poweroff": { title: "Power Off", icon: "system-shutdown-symbolic",
                      text: function (s) { return "The system will power off automatically in " + s + "."; },
                      buttons: [{ id: "reboot", label: "Restart" }, { id: "poweroff", label: "Power Off" }] }
    })
    readonly property var current: copy[action] || copy["poweroff"]

    function seconds(n) { return n === 1 ? "1 second" : n + " seconds"; }
    function cancel() { shell.endSessionAction = ""; }
    function confirm(id) {
        shell.endSessionAction = "";
        shell.ubuntu.power(id);
    }

    transientParent: null
    LayerShell.Window.scope: "asiros-end-session"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom
                               | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityExclusive
    flags: Qt.FramelessWindowHint
    visible: action !== ""
    width: shell.width
    height: shell.height
    color: "transparent"
    title: "AsirOS End Session"

    onVisibleChanged: {
        if (visible) {
            remaining = 60;
            countdown.restart();
            card.scale = 0.94;
            card.opacity = 0;
            appear.restart();
            keys.forceActiveFocus();
        } else {
            countdown.stop();
        }
    }

    Timer {
        id: countdown
        interval: 1000
        repeat: true
        onTriggered: {
            dlg.remaining -= 1;
            if (dlg.remaining <= 0) {
                stop();
                dlg.confirm(dlg.current.buttons[dlg.current.buttons.length - 1].id);
            }
        }
    }

    // Dimmed screen; a click outside the card cancels, as in Ubuntu.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.55)
        MouseArea { anchors.fill: parent; onClicked: dlg.cancel() }
    }

    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: dlg.cancel()
        Keys.onReturnPressed: dlg.confirm(dlg.current.buttons[dlg.current.buttons.length - 1].id)
        Keys.onEnterPressed: dlg.confirm(dlg.current.buttons[dlg.current.buttons.length - 1].id)
    }

    ParallelAnimation {
        id: appear
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: AsirTheme.durationFast; easing.type: Easing.OutCubic }
        NumberAnimation { target: card; property: "scale"; to: 1; duration: AsirTheme.durationFast; easing.type: Easing.OutCubic }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 460)
        height: body.implicitHeight + 32
        radius: 22
        color: AsirTheme.surface
        border.width: 1
        border.color: AsirTheme.border
        MouseArea { anchors.fill: parent }   // clicks on the card do not cancel

        ColumnLayout {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            spacing: 0

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 12
                Layout.preferredWidth: 56
                Layout.preferredHeight: 56
                radius: 28
                color: AsirTheme.accentSoft
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 26; height: 26
                    isMask: true
                    color: AsirTheme.accent
                    source: dlg.current.icon
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 14
                text: dlg.current.title
                font.family: AsirTheme.fontFamily
                font.pixelSize: 22
                font.weight: Font.Bold
                color: AsirTheme.textPrimary
            }
            Text {
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: dlg.current.text(dlg.seconds(dlg.remaining))
                font.family: AsirTheme.fontFamily
                font.pixelSize: 14
                color: AsirTheme.textSecondary
            }
            Rectangle {   // countdown bar
                Layout.fillWidth: true
                Layout.topMargin: 18
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                Layout.preferredHeight: 4
                radius: 2
                color: AsirTheme.glassFillSubtle
                Rectangle {
                    width: parent.width * dlg.remaining / 60
                    height: parent.height
                    radius: 2
                    color: AsirTheme.accent
                    Behavior on width { NumberAnimation { duration: 950 } }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 20
                spacing: 8
                AsirButton {
                    Layout.fillWidth: true
                    text: "Cancel"
                    onClicked: dlg.cancel()
                }
                Repeater {
                    model: dlg.current.buttons
                    delegate: AsirButton {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        text: modelData.label
                        primary: index === dlg.current.buttons.length - 1
                        onClicked: dlg.confirm(modelData.id)
                    }
                }
            }
        }
    }
}
