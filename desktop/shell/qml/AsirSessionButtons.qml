// AsirOS 1.0 — Lock / Sleep / Log Out / Restart / Power Off.
// Lock and Sleep act at once; Log Out, Restart and Power Off open AsirEndSessionDialog, which
// asks first and counts down, as Ubuntu does. logind and polkit decide whether the user may do
// them, exactly as for the same command in a terminal.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

RowLayout {
    id: buttons
    required property var shell
    spacing: 6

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
            readonly property bool isLive: !!(buttons.shell.ubuntu.info && buttons.shell.ubuntu.info.os && buttons.shell.ubuntu.info.os.live)
            visible: !(modelData.id === "lock" && isLive)
            implicitWidth: visible ? 34 : 0
            implicitHeight: 34
            hoverEnabled: true
            focusPolicy: Qt.NoFocus
            Accessible.name: modelData.label

            background: Rectangle {
                radius: 17
                color: btn.hovered ? AsirTheme.surfaceHover : AsirTheme.glassFillSubtle
                border.width: 1
                border.color: btn.hovered ? AsirTheme.accent : AsirTheme.border
                Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }
            }
            contentItem: Kirigami.Icon {
                implicitWidth: 16
                implicitHeight: 16
                isMask: true
                Kirigami.Theme.inherit: false
                Kirigami.Theme.textColor: AsirTheme.textPrimary
                color: AsirTheme.textPrimary
                source: btn.modelData.icon
                onColorChanged: { var s = source; source = ""; source = s; }
            }

            ToolTip.visible: hovered
            ToolTip.delay: 400
            ToolTip.text: modelData.label

            onClicked: {
                buttons.shell.closePopups();
                if (modelData.confirm)
                    buttons.shell.endSessionAction = modelData.id;   // Ubuntu-style dialog with countdown
                else if (modelData.id === "lock")
                    buttons.shell.lockScreen();   // live: password-free AsirLiveLock
                else
                    buttons.shell.ubuntu.power(modelData.id);
            }
        }
    }
}
