import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    width: 1440
    height: 900

    property bool darkMode: config.darkMode !== "false"
    property color bgColor: darkMode ? "#0F172A" : "#F8FAFC"
    property color surfaceColor: darkMode ? "#1E293B" : "#FFFFFF"
    property color borderColor: darkMode ? "#334155" : "#CBD5E1"
    property color textPrimary: darkMode ? "#F8FAFC" : "#0F172A"
    property color textMuted: darkMode ? "#94A3B8" : "#475569"
    property color accentColor: config.accentColor || "#2563EB"

    color: bgColor

    RowLayout {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 24

        Text {
            text: "AsirOS 1.0 — Dawn"
            color: root.textPrimary
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }

        Item { Layout.fillWidth: true }

        Button {
            text: root.darkMode ? "Light Mode" : "Dark Mode"
            onClicked: root.darkMode = !root.darkMode
        }
    }

    Rectangle {
        id: loginCard
        width: 380
        implicitHeight: cardLayout.implicitHeight + 48
        anchors.centerIn: parent
        radius: 16
        color: root.surfaceColor
        border.color: root.borderColor
        border.width: 1

        ColumnLayout {
            id: cardLayout
            anchors.fill: parent
            anchors.margins: 24
            spacing: 16

            Text {
                text: "Sign in to AsirOS"
                color: root.textPrimary
                font.pixelSize: 22
                font.weight: Font.DemiBold
                Layout.alignment: Qt.AlignHCenter
            }

            Text {
                text: "Asir Desktop Environment (Wayland)"
                color: root.textMuted
                font.pixelSize: 13
                Layout.alignment: Qt.AlignHCenter
            }

            TextField {
                id: userField
                Layout.fillWidth: true
                placeholderText: "Username"
                text: userModel.lastUser
            }

            TextField {
                id: passwordField
                Layout.fillWidth: true
                placeholderText: "Password"
                echoMode: TextInput.Password
                focus: true
                onAccepted: sddm.login(userField.text, passwordField.text, sessionModel.lastIndex)
            }

            Text {
                id: errorMessage
                visible: text.length > 0
                color: "#EF4444"
                font.pixelSize: 12
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }

            Button {
                text: "Sign In"
                Layout.fillWidth: true
                onClicked: sddm.login(userField.text, passwordField.text, sessionModel.lastIndex)
            }
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            errorMessage.text = "Authentication failed. Please try again."
            passwordField.text = ""
            passwordField.focus = true
        }
    }
}
