import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: field
    property alias text: input.text
    property alias placeholderText: input.placeholderText
    property string shortcutHint: ""
    signal accepted()
    signal cleared()

    implicitHeight: AsirTheme.minControlHeight + 4
    radius: AsirTheme.radiusMd
    color: AsirTheme.glassFillSubtle
    border.width: input.activeFocus ? 1.5 : 1
    border.color: input.activeFocus ? AsirTheme.accent : AsirTheme.borderSubtle

    function forceInputFocus() { input.forceActiveFocus(); }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: AsirTheme.spaceMd
        anchors.rightMargin: AsirTheme.spaceSm
        spacing: AsirTheme.spaceSm

        Text {
            text: "⌕"
            font.pixelSize: AsirTheme.fontHeading
            color: input.activeFocus ? AsirTheme.accent : AsirTheme.textMuted
        }

        TextField {
            id: input
            Layout.fillWidth: true
            color: AsirTheme.textPrimary
            placeholderTextColor: AsirTheme.textMuted
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontBody
            background: null
            selectByMouse: true
            Accessible.role: Accessible.EditableText
            Accessible.name: placeholderText
            onAccepted: field.accepted()
        }

        Rectangle {
            visible: field.shortcutHint.length > 0 && input.text.length === 0
            implicitWidth: hintText.implicitWidth + 12
            implicitHeight: 22
            radius: 6
            color: AsirTheme.surface
            border.width: 1
            border.color: AsirTheme.borderSubtle
            Text {
                id: hintText
                anchors.centerIn: parent
                text: field.shortcutHint
                font.family: AsirTheme.fontMono
                font.pixelSize: 11
                color: AsirTheme.textMuted
            }
        }

        AsirButton {
            visible: input.text.length > 0
            text: "×"
            implicitWidth: 28
            implicitHeight: 26
            leftPadding: 4
            rightPadding: 4
            onClicked: {
                input.text = "";
                field.cleared();
                input.forceActiveFocus();
            }
        }
    }
}
