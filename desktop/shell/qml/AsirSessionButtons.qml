// AsirOS 1.0 — Lock / Sleep / Log Out / Restart / Power Off.
// Actions that end the session need a second click within 3 s; logind and polkit decide
// whether the user may do them, exactly as for the same command in a terminal.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

RowLayout {
    id: buttons
    required property var shell
    spacing: 6

    Text {
        id: confirmHint
        visible: text !== ""
        text: ""
        font.family: AsirTheme.fontFamily
        font.pixelSize: 11
        font.weight: Font.Medium
        color: AsirTheme.danger
        Layout.rightMargin: 4
    }

    Repeater {
        model: [
            { id: "lock",     icon: "system-lock-screen-symbolic", label: "Lock",      confirm: false },
            { id: "suspend",  icon: "system-suspend-symbolic",     label: "Sleep",     confirm: false },
            { id: "logout",   icon: "system-log-out-symbolic",     label: "Log Out",   confirm: true },
            { id: "reboot",   icon: "system-reboot-symbolic",      label: "Restart",   confirm: true },
            { id: "poweroff", icon: "system-shutdown-symbolic",    label: "Power Off", confirm: true }
        ]
        delegate: AbstractButton {
            id: btn
            required property var modelData
            property bool armed: false
            readonly property bool isLive: !!(buttons.shell.ubuntu.info && buttons.shell.ubuntu.info.os && buttons.shell.ubuntu.info.os.live)
            visible: !(modelData.id === "lock" && isLive)
            implicitWidth: visible ? 34 : 0
            implicitHeight: 34
            hoverEnabled: true
            focusPolicy: Qt.NoFocus
            Accessible.name: modelData.label

            background: Rectangle {
                radius: 17
                color: btn.armed ? AsirTheme.danger
                     : btn.hovered ? AsirTheme.glassFillSubtle : "transparent"
                border.width: 1
                border.color: btn.armed ? AsirTheme.danger : AsirTheme.glassBorderSubtle
            }
            contentItem: Kirigami.Icon {
                implicitWidth: 16
                implicitHeight: 16
                isMask: true
                Kirigami.Theme.inherit: false
                Kirigami.Theme.textColor: btn.armed ? "#FFFFFF" : AsirTheme.textPrimary
                color: btn.armed ? "#FFFFFF" : AsirTheme.textPrimary
                source: btn.modelData.icon
            }

            Timer {
                id: disarm
                interval: 3000
                onTriggered: { btn.armed = false; confirmHint.text = ""; }
            }

            onClicked: {
                if (modelData.confirm && !armed) {
                    armed = true;
                    confirmHint.text = "Click again to " + modelData.label.toLowerCase();
                    disarm.restart();
                    return;
                }
                armed = false;
                confirmHint.text = "";
                buttons.shell.closePopups();
                if (modelData.id === "lock")
                    buttons.shell.lockScreen();   // live: password-free AsirLiveLock
                else
                    buttons.shell.ubuntu.power(modelData.id);
            }
        }
    }
}
