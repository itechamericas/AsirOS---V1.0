import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

Rectangle {
    id: root
    width: 1440
    height: 900

    property bool darkMode: config.darkMode !== "false"
    property color textPrimary: darkMode ? "#F8FAFC" : "#0F172A"
    property color textMuted: darkMode ? "#CBD5E1" : "#475569"
    property color accentColor: config.accentColor || "#4C8DFF"
    property color glassFill: darkMode ? "#8A0E1626" : "#BAFFFFFF"
    property color glassBorder: darkMode ? "#36FFFFFF" : "#C4FFFFFF"
    property color inputFill: darkMode ? "#5C1E293B" : "#B0F8FAFC"
    property string clockTime: Qt.formatTime(new Date(), "HH:mm")
    property string clockDate: Qt.formatDate(new Date(), "dddd, MMMM d")

    color: darkMode ? "#050914" : "#E6F0FF"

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

    // Dawn Aurora Mesh Wallpaper
    Canvas {
        id: auroraBg
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections {
            target: root
            function onDarkModeChanged() { auroraBg.requestPaint() }
        }
        onPaint: {
            var ctx = getContext("2d");
            var w = width, h = height;
            if (w <= 0 || h <= 0) return;

            var bg = ctx.createLinearGradient(0, 0, w, h);
            if (root.darkMode) {
                bg.addColorStop(0.0, "#050914");
                bg.addColorStop(0.5, "#0B1328");
                bg.addColorStop(1.0, "#090D1D");
            } else {
                bg.addColorStop(0.0, "#DCEBFF");
                bg.addColorStop(0.5, "#EEF4FF");
                bg.addColorStop(1.0, "#E5E7FF");
            }
            ctx.fillStyle = bg;
            ctx.fillRect(0, 0, w, h);

            function orb(cx, cy, r, c0, c1) {
                var g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
                g.addColorStop(0.0, c0);
                g.addColorStop(0.55, c1);
                g.addColorStop(1.0, "rgba(0,0,0,0)");
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, w, h);
            }

            if (root.darkMode) {
                orb(w * 0.22, h * 0.24, w * 0.48, "rgba(59, 130, 246, 0.45)", "rgba(37, 99, 235, 0.10)");
                orb(w * 0.78, h * 0.26, w * 0.44, "rgba(6, 182, 212, 0.35)", "rgba(14, 116, 144, 0.08)");
                orb(w * 0.65, h * 0.78, w * 0.48, "rgba(139, 92, 246, 0.38)", "rgba(109, 40, 217, 0.08)");
                orb(w * 0.18, h * 0.84, w * 0.38, "rgba(236, 72, 153, 0.24)", "rgba(217, 119, 6, 0.05)");
            } else {
                orb(w * 0.22, h * 0.24, w * 0.48, "rgba(59, 130, 246, 0.32)", "rgba(147, 197, 253, 0.08)");
                orb(w * 0.78, h * 0.26, w * 0.44, "rgba(56, 189, 248, 0.32)", "rgba(186, 230, 253, 0.08)");
                orb(w * 0.65, h * 0.78, w * 0.48, "rgba(167, 139, 250, 0.30)", "rgba(221, 214, 254, 0.08)");
            }
        }
    }

    // Floating Top Pill Bar
    RowLayout {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 24

        Rectangle {
            height: 36
            width: brandLbl.implicitWidth + 28
            radius: 12
            color: root.glassFill
            border.width: 1
            border.color: root.glassBorder
            Text {
                id: brandLbl
                anchors.centerIn: parent
                text: "AsirOS 1.0  •  Dawn"
                color: root.textPrimary
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }

        Item { Layout.fillWidth: true }

        Rectangle {
            height: 36
            width: modeLbl.implicitWidth + 28
            radius: 12
            color: root.glassFill
            border.width: 1
            border.color: root.glassBorder
            Text {
                id: modeLbl
                anchors.centerIn: parent
                text: root.darkMode ? "☀ Light Mode" : "☾ Dark Mode"
                color: root.textPrimary
                font.pixelSize: 13
                font.weight: Font.Medium
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.darkMode = !root.darkMode
            }
        }
    }

    // Lock Screen Clock above Card
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: loginCardContainer.top
        anchors.bottomMargin: 28
        spacing: 4

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.clockTime
            color: root.textPrimary
            font.pixelSize: 64
            font.weight: Font.Light
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.clockDate
            color: root.textMuted
            font.pixelSize: 16
            font.weight: Font.Medium
        }
    }

    // Frosted Glass Login Card
    Item {
        id: loginCardContainer
        width: 400
        height: cardLayout.implicitHeight + 56
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 44

        // Drop shadow
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 8
            anchors.bottomMargin: -8
            radius: 24
            color: root.darkMode ? "#66000000" : "#220F172A"
        }

        Rectangle {
            id: loginCard
            anchors.fill: parent
            radius: 22
            clip: true
            color: "transparent"

            ShaderEffectSource {
                id: cardBackdrop
                anchors.fill: parent
                sourceItem: auroraBg
                live: true
                hideSource: false
                sourceRect: Qt.rect(loginCardContainer.x, loginCardContainer.y, loginCardContainer.width, loginCardContainer.height)
                visible: false
            }

            MultiEffect {
                anchors.fill: parent
                source: cardBackdrop
                blurEnabled: true
                blur: 0.78
                blurMax: 32
                saturation: 0.25
            }

            Rectangle {
                anchors.fill: parent
                radius: 22
                color: root.glassFill
            }

            // Specular rim sheen
            Rectangle {
                anchors.fill: parent
                radius: 22
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.darkMode ? "#38FFFFFF" : "#D8FFFFFF" }
                    GradientStop { position: 0.22; color: "#00FFFFFF" }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: 22
                color: "transparent"
                border.width: 1
                border.color: root.glassBorder
            }

            ColumnLayout {
                id: cardLayout
                anchors.fill: parent
                anchors.margins: 28
                spacing: 14

                // User Avatar Ring
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 60; height: 60; radius: 30
                    color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.25)
                    border.width: 2
                    border.color: root.accentColor
                    Text {
                        anchors.centerIn: parent
                        text: userField.text.length > 0 ? userField.text.charAt(0).toUpperCase() : "A"
                        color: root.textPrimary
                        font.pixelSize: 24
                        font.weight: Font.Bold
                    }
                }

                Text {
                    text: "Sign in to AsirOS"
                    color: root.textPrimary
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: "Asir Desktop Environment (Wayland)"
                    color: root.textMuted
                    font.pixelSize: 12
                    Layout.alignment: Qt.AlignHCenter
                }

                TextField {
                    id: userField
                    Layout.fillWidth: true
                    implicitHeight: 42
                    placeholderText: "Username"
                    text: userModel.lastUser
                    color: root.textPrimary
                    placeholderTextColor: root.textMuted
                    background: Rectangle {
                        radius: 12
                        color: root.inputFill
                        border.width: 1
                        border.color: userField.activeFocus ? root.accentColor : root.glassBorder
                    }
                }

                TextField {
                    id: passwordField
                    Layout.fillWidth: true
                    implicitHeight: 42
                    placeholderText: "Password"
                    echoMode: TextInput.Password
                    focus: true
                    color: root.textPrimary
                    placeholderTextColor: root.textMuted
                    onAccepted: sddm.login(userField.text, passwordField.text, sessionModel.lastIndex)
                    background: Rectangle {
                        radius: 12
                        color: root.inputFill
                        border.width: 1
                        border.color: passwordField.activeFocus ? root.accentColor : root.glassBorder
                    }
                }

                Text {
                    id: errorMessage
                    visible: text.length > 0
                    color: "#FB7185"
                    font.pixelSize: 12
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    radius: 12
                    color: signInArea.pressed ? Qt.darker(root.accentColor, 1.1)
                         : signInArea.containsMouse ? Qt.lighter(root.accentColor, 1.1)
                         : root.accentColor

                    Text {
                        anchors.centerIn: parent
                        text: "Sign In"
                        color: "#FFFFFF"
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: signInArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sddm.login(userField.text, passwordField.text, sessionModel.lastIndex)
                    }
                }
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
