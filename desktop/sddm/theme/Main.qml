// AsirOS 1.0 — Modern Enterprise Lock & Sign-In Screen (SDDM Qt 6)
// Two-stage Windows Server–inspired lock curtain + centered sign-in experience
// with full-bleed Fusion background, user switcher, session selector, and power controls.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    width: 1440
    height: 900

    property bool darkMode: config.darkMode !== "false"
    property bool signInMode: config.startOnSignIn === "true"
    property bool otherUserMode: false
    property bool showPassword: false
    property bool powerMenuOpen: false
    property bool sessionMenuOpen: false
    property int selectedSession: sessionModel ? sessionModel.lastIndex : 0
    property string selectedUser: userModel ? userModel.lastUser : ""

    property color textPrimary: "#F8FAFC"
    property color textSecondary: "#CBD5E1"
    property color textMuted: "#94A3B8"
    property color accentColor: config.accentColor || "#2563EB"
    property color surfaceFill: darkMode ? "#CC0B1324" : "#CC142442"
    property color surfaceBorder: "#33FFFFFF"
    property color inputFill: "#400F172A"

    property string clockTime: Qt.formatTime(new Date(), "HH:mm")
    property string clockDate: Qt.formatDate(new Date(), "dddd, MMMM d")

    color: "#060D1C"

    function enterSignIn() {
        if (!signInMode) {
            signInMode = true;
            passwordField.forceActiveFocus();
        }
    }

    function submitLogin() {
        var user = otherUserMode ? otherUserField.text.trim() : (selectedUser || userFieldFallback());
        if (user.length === 0) {
            errorMessage.text = "Enter a username to sign in.";
            return;
        }
        errorMessage.text = "";
        sddm.login(user, passwordField.text, selectedSession);
    }

    function userFieldFallback() {
        if (userModel && userModel.count > 0)
            return userModel.lastUser || "";
        return "";
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            var now = new Date();
            root.clockTime = Qt.formatTime(now, "HH:mm");
            root.clockDate = Qt.formatDate(now, "dddd, MMMM d");
        }
    }

    // Full-bleed Fusion Enterprise Background Image
    Image {
        id: bgImage
        anchors.fill: parent
        source: config.background || "background.svg"
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    // Subtle dark scrim that deepens when transitioning from Lock Curtain -> Sign-In
    Rectangle {
        anchors.fill: parent
        color: root.signInMode ? (root.darkMode ? "#78050A14" : "#550B1830")
                               : (root.darkMode ? "#2E050A14" : "#180B1830")
        Behavior on color { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }
    }

    // =========================================================================
    // STAGE 1: LOCK SCREEN CURTAIN (Windows Server style — bottom-left clock)
    // =========================================================================
    Item {
        id: lockCurtain
        anchors.fill: parent
        visible: !root.signInMode
        focus: !root.signInMode

        Keys.onPressed: (event) => {
            event.accepted = true;
            root.enterSignIn();
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.enterSignIn()
        }

        // Bottom-left large enterprise clock & date
        Column {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 56
            anchors.bottomMargin: 56
            spacing: 4

            Text {
                text: root.clockTime
                color: "#FFFFFF"
                font.pixelSize: 96
                font.weight: Font.Light
                font.features: { "tnum": 1 }
            }
            Text {
                text: root.clockDate
                color: "#E2E8F0"
                font.pixelSize: 28
                font.weight: Font.Normal
            }
            Text {
                text: "Press any key or click to sign in"
                color: "#94A3B8"
                font.pixelSize: 13
                topPadding: 14
            }
        }

        // Top-left subtle OS badge
        Text {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 28
            text: "AsirOS 1.0  ·  Fusion"
            color: "#CBD5E1"
            font.pixelSize: 13
            font.weight: Font.Medium
        }
    }

    // =========================================================================
    // STAGE 2: MODERN WINDOWS SERVER SIGN-IN VIEW
    // =========================================================================
    Item {
        id: signInView
        anchors.fill: parent
        visible: root.signInMode
        opacity: root.signInMode ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        // Clicking empty background closes open popups
        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.powerMenuOpen = false;
                root.sessionMenuOpen = false;
            }
        }

        // Top-left OS & host header
        RowLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 28

            Text {
                text: "AsirOS 1.0  ·  " + (sddm.hostName || "Workstation")
                color: root.textSecondary
                font.pixelSize: 13
                font.weight: Font.Medium
            }

            Item { Layout.fillWidth: true }

            Text {
                text: root.clockTime + "  ·  " + root.clockDate
                color: root.textSecondary
                font.pixelSize: 13
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
            }
        }

        // Centered Windows-Server-style Sign-In Stack (Avatar + Name + Inline Password)
        ColumnLayout {
            id: centerStack
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -18
            width: 340
            spacing: 16

            // Large circular user avatar
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 112
                height: 112
                radius: 56
                color: "#33FFFFFF"
                border.width: 2
                border.color: "#66FFFFFF"

                Text {
                    anchors.centerIn: parent
                    text: {
                        var u = root.otherUserMode ? otherUserField.text : root.selectedUser;
                        return u && u.length > 0 ? u.charAt(0).toUpperCase() : "A";
                    }
                    color: "#FFFFFF"
                    font.pixelSize: 44
                    font.weight: Font.Medium
                }
            }

            // Active username heading
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.otherUserMode ? "Other user" : (root.selectedUser || "Sign in")
                color: root.textPrimary
                font.pixelSize: 28
                font.weight: Font.Normal
            }

            // Username input (shown when "Other user" is selected)
            TextField {
                id: otherUserField
                visible: root.otherUserMode
                Layout.fillWidth: true
                implicitHeight: 42
                placeholderText: "Username"
                color: root.textPrimary
                placeholderTextColor: root.textMuted
                font.pixelSize: 14
                leftPadding: 14
                rightPadding: 14
                onAccepted: passwordField.forceActiveFocus()
                background: Rectangle {
                    radius: 8
                    color: root.inputFill
                    border.width: otherUserField.activeFocus ? 2 : 1
                    border.color: otherUserField.activeFocus ? root.accentColor : root.surfaceBorder
                }
            }

            // Inline Windows-Server-style password bar with Show/Hide + Submit arrow
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                radius: 8
                color: root.inputFill
                border.width: passwordField.activeFocus ? 2 : 1
                border.color: passwordField.activeFocus ? root.accentColor : root.surfaceBorder

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 4
                    spacing: 4

                    TextField {
                        id: passwordField
                        Layout.fillWidth: true
                        placeholderText: "Password"
                        echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                        color: root.textPrimary
                        placeholderTextColor: root.textMuted
                        font.pixelSize: 14
                        background: null
                        onAccepted: root.submitLogin()
                        Keys.onEscapePressed: root.signInMode = false
                    }

                    // Show / Hide password toggle
                    Rectangle {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        radius: 6
                        color: eyeArea.containsMouse ? "#26FFFFFF" : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: root.showPassword ? "●" : "◉"
                            color: root.textSecondary
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: eyeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.showPassword = !root.showPassword
                        }
                    }

                    // Right-hand Submit arrow button (→)
                    Rectangle {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 34
                        radius: 6
                        color: submitArea.pressed ? Qt.darker(root.accentColor, 1.15)
                             : submitArea.containsMouse ? Qt.lighter(root.accentColor, 1.1)
                             : root.accentColor
                        Text {
                            anchors.centerIn: parent
                            text: "→"
                            color: "#FFFFFF"
                            font.pixelSize: 18
                            font.weight: Font.Bold
                        }
                        MouseArea {
                            id: submitArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.submitLogin()
                        }
                    }
                }
            }

            // Authentication error feedback
            Text {
                id: errorMessage
                visible: text.length > 0
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                color: "#FDA4AF"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
        }

        // Bottom-left User Switcher (Windows Server style)
        Column {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 32
            anchors.bottomMargin: 28
            spacing: 6

            Repeater {
                model: userModel
                delegate: Rectangle {
                    required property string name
                    required property string realName
                    readonly property bool selected: !root.otherUserMode && root.selectedUser === name
                    width: 220
                    height: 44
                    radius: 8
                    color: selected ? "#38FFFFFF" : (uArea.containsMouse ? "#22FFFFFF" : "transparent")
                    border.width: selected ? 1 : 0
                    border.color: "#55FFFFFF"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Rectangle {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 14
                            color: selected ? root.accentColor : "#33FFFFFF"
                            Text {
                                anchors.centerIn: parent
                                text: name.length > 0 ? name.charAt(0).toUpperCase() : "U"
                                color: "#FFFFFF"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: realName.length > 0 ? realName : name
                            color: root.textPrimary
                            font.pixelSize: 13
                            font.weight: selected ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: uArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.otherUserMode = false;
                            root.selectedUser = name;
                            errorMessage.text = "";
                            passwordField.forceActiveFocus();
                        }
                    }
                }
            }

            // "Other user" switcher entry
            Rectangle {
                width: 220
                height: 40
                radius: 8
                color: root.otherUserMode ? "#38FFFFFF" : (otherArea.containsMouse ? "#22FFFFFF" : "transparent")
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    spacing: 10
                    Text { text: "+"; color: root.textSecondary; font.pixelSize: 16; font.weight: Font.Bold }
                    Text { text: "Other user"; color: root.textSecondary; font.pixelSize: 13 }
                }
                MouseArea {
                    id: otherArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.otherUserMode = true;
                        errorMessage.text = "";
                        otherUserField.forceActiveFocus();
                    }
                }
            }
        }

        // Bottom-right Enterprise Utility Bar (Session, Lock Curtain, Power)
        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 32
            anchors.bottomMargin: 28
            spacing: 10

            // Session selector button
            Rectangle {
                height: 38
                width: sessLbl.implicitWidth + 24
                radius: 8
                color: sessBtnArea.containsMouse ? "#33FFFFFF" : "#22FFFFFF"
                border.width: 1
                border.color: root.surfaceBorder
                Text {
                    id: sessLbl
                    anchors.centerIn: parent
                    text: "Session ▾"
                    color: root.textPrimary
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: sessBtnArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.powerMenuOpen = false;
                        root.sessionMenuOpen = !root.sessionMenuOpen;
                    }
                }
            }

            // Power menu button
            Rectangle {
                height: 38
                width: pwrLbl.implicitWidth + 24
                radius: 8
                color: pwrBtnArea.containsMouse ? "#33FFFFFF" : "#22FFFFFF"
                border.width: 1
                border.color: root.surfaceBorder
                Text {
                    id: pwrLbl
                    anchors.centerIn: parent
                    text: "⏻ Power"
                    color: root.textPrimary
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: pwrBtnArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.sessionMenuOpen = false;
                        root.powerMenuOpen = !root.powerMenuOpen;
                    }
                }
            }
        }

        // Session chooser popup
        Rectangle {
            visible: root.sessionMenuOpen
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 126
            anchors.bottomMargin: 74
            width: 220
            height: sessCol.implicitHeight + 16
            radius: 10
            color: root.surfaceFill
            border.width: 1
            border.color: root.surfaceBorder

            Column {
                id: sessCol
                anchors.fill: parent
                anchors.margins: 8
                spacing: 4
                Repeater {
                    model: sessionModel
                    delegate: Rectangle {
                        required property int index
                        required property string name
                        width: parent.width
                        height: 34
                        radius: 6
                        color: root.selectedSession === index ? root.accentColor
                             : sItemArea.containsMouse ? "#26FFFFFF" : "transparent"
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            text: name
                            color: "#FFFFFF"
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: sItemArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.selectedSession = index;
                                root.sessionMenuOpen = false;
                            }
                        }
                    }
                }
            }
        }

        // Power actions popup (Suspend, Restart, Shut Down)
        Rectangle {
            visible: root.powerMenuOpen
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 32
            anchors.bottomMargin: 74
            width: 170
            height: pwrCol.implicitHeight + 16
            radius: 10
            color: root.surfaceFill
            border.width: 1
            border.color: root.surfaceBorder

            Column {
                id: pwrCol
                anchors.fill: parent
                anchors.margins: 8
                spacing: 4

                Repeater {
                    model: [
                        { id: "suspend",  label: "Suspend",   enabled: sddm.canSuspend },
                        { id: "reboot",   label: "Restart",   enabled: sddm.canReboot },
                        { id: "poweroff", label: "Shut Down", enabled: sddm.canPowerOff }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        width: parent.width
                        height: 34
                        radius: 6
                        opacity: modelData.enabled ? 1.0 : 0.45
                        color: pItemArea.containsMouse && modelData.enabled ? "#26FFFFFF" : "transparent"
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            text: modelData.label
                            color: "#FFFFFF"
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: pItemArea
                            anchors.fill: parent
                            enabled: modelData.enabled
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.powerMenuOpen = false;
                                if (modelData.id === "suspend") sddm.suspend();
                                else if (modelData.id === "reboot") sddm.reboot();
                                else if (modelData.id === "poweroff") sddm.powerOff();
                            }
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.signInMode = true;
            errorMessage.text = "The username or password is incorrect. Try again.";
            passwordField.text = "";
            passwordField.forceActiveFocus();
        }
    }
}
