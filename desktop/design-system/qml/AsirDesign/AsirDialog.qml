import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: dlg
    property string title: ""
    property string message: ""
    property string confirmText: "Confirm"
    property string cancelText: "Cancel"
    property bool destructive: false
    signal confirmed()
    signal cancelled()

    modal: true
    focus: true
    anchors.centerIn: Overlay.overlay
    width: Math.min(440, parent ? parent.width - 32 : 440)
    padding: AsirTheme.spaceXl

    background: AsirSurface {
        elevated: true
        radius: AsirTheme.radiusXl
        border.color: AsirTheme.border
    }

    contentItem: ColumnLayout {
        spacing: AsirTheme.spaceMd

        Text {
            visible: dlg.title.length > 0
            text: dlg.title
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontTitle
            font.weight: Font.DemiBold
            color: AsirTheme.textPrimary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Text {
            visible: dlg.message.length > 0
            text: dlg.message
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontBody
            color: AsirTheme.textSecondary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: AsirTheme.spaceSm
            spacing: AsirTheme.spaceSm

            Item { Layout.fillWidth: true }

            AsirButton {
                text: dlg.cancelText
                onClicked: {
                    dlg.cancelled();
                    dlg.close();
                }
            }

            AsirButton {
                text: dlg.confirmText
                primary: true
                onClicked: {
                    dlg.confirmed();
                    dlg.close();
                }
            }
        }
    }
}
