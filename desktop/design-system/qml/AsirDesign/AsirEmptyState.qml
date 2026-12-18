import QtQuick
import QtQuick.Layouts

Item {
    id: stateBox
    property string iconText: "○"
    property string title: "Nothing here yet"
    property string subtitle: ""
    property string actionText: ""
    property bool isError: false
    signal actionClicked()

    implicitHeight: layout.implicitHeight + AsirTheme.spaceXl * 2

    ColumnLayout {
        id: layout
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 360)
        spacing: AsirTheme.spaceSm

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 52
            height: 52
            radius: 14
            color: stateBox.isError ? Qt.rgba(AsirTheme.danger.r, AsirTheme.danger.g, AsirTheme.danger.b, 0.14) : AsirTheme.accentSoft
            border.width: 1
            border.color: stateBox.isError ? AsirTheme.danger : AsirTheme.borderSubtle

            Text {
                anchors.centerIn: parent
                text: stateBox.iconText
                font.pixelSize: 22
                color: stateBox.isError ? AsirTheme.danger : AsirTheme.accent
            }
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: stateBox.title
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontHeading
            font.weight: Font.DemiBold
            color: AsirTheme.textPrimary
            wrapMode: Text.WordWrap
        }

        Text {
            visible: stateBox.subtitle.length > 0
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: stateBox.subtitle
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontCaption
            color: AsirTheme.textMuted
            wrapMode: Text.WordWrap
        }

        AsirButton {
            visible: stateBox.actionText.length > 0
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: AsirTheme.spaceSm
            text: stateBox.actionText
            primary: !stateBox.isError
            onClicked: stateBox.actionClicked()
        }
    }
}
