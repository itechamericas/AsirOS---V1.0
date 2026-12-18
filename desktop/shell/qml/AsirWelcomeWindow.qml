// AsirOS 1.0 — first-login welcome. Shown once (Settings > Desktop can show it again).
// In the live session it also introduces the developer behind AsirOS (AsirDeveloperCard).
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

Window {
    id: win
    required property var shell

    readonly property bool live: shell.ubuntu.isLive
    // ADE also runs standalone on Debian/Ubuntu: name the host system, not always Ubuntu.
    readonly property string osName: shell.sys.osName || ""
    readonly property bool onAsirOS: osName.indexOf("AsirOS") === 0
    readonly property string baseName: onAsirOS || osName === "" ? "Ubuntu" : osName.split(" ")[0]
    readonly property int fixedHeight: live ? 700 : 500

    transientParent: null
    visible: shell.welcomeOpen
    width: 720
    height: fixedHeight
    minimumWidth: 720
    minimumHeight: fixedHeight
    maximumWidth: 720
    maximumHeight: fixedHeight
    title: "Welcome to AsirOS"
    color: AsirTheme.canvas

    onClosing: function (close) {
        close.accepted = false;
        win.shell.finishWelcome();
    }

    AsirWallpaper {
        anchors.fill: parent
        opacity: 0.55
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 36
        spacing: 18

        RowLayout {
            spacing: 18
            Image {
                fillMode: Image.PreserveAspectFit
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                sourceSize: Qt.size(128, 128)
                source: AsirTheme.darkMode ? "file:///usr/share/asiros/branding/asiros-logo-dark.svg"
                                           : "file:///usr/share/asiros/branding/asiros-logo-light.svg"
            }
            ColumnLayout {
                spacing: 4
                Text {
                    text: "Welcome to AsirOS"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 28
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: win.live ? "You are running AsirOS live. Try everything, then install it from the dock."
                                   : (win.onAsirOS || win.osName === ""
                                      ? "A secure, Wayland-native desktop on Ubuntu LTS. Here is how to get going."
                                      : "A Wayland-native desktop running on " + win.osName + ". Here is how to get going.")
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 14
                    color: AsirTheme.textSecondary
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: 14
            rowSpacing: 14

            Repeater {
                model: [
                    { icon: "plasmadiscover", title: "Get apps", text: "The App Store installs from the " + win.baseName + " archive and Flatpak. Apps appear in the launcher as soon as they are installed.", action: "store" },
                    { icon: "preferences-desktop-theme-global", title: "Make it yours", text: "Light or dark style, accent color, frosted glass and night light.", action: "appearance" },
                    { icon: "utilities-terminal", title: "Terminal", text: "Your real " + win.baseName + " shell: apt, systemctl and everything you know.", action: "terminal" },
                    { icon: "preferences-security", title: win.onAsirOS ? "Protected by default" : "Security", text: win.onAsirOS ? "Firewall, AppArmor and a hardened kernel are on. Check them in Settings > Security."
                                         : "Check the firewall and AppArmor status in Settings > Security.", action: "security" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 16
                    color: cardArea.containsMouse ? AsirTheme.surfaceHover : AsirTheme.surface
                    border.width: 1
                    border.color: cardArea.containsMouse ? AsirTheme.accent : AsirTheme.borderSubtle
                    Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 8
                        Kirigami.Icon {
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            source: modelData.icon
                        }
                        Text {
                            text: modelData.title
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            color: AsirTheme.textPrimary
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.text
                            wrapMode: Text.WordWrap
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 12
                            color: AsirTheme.textSecondary
                        }
                        Item { Layout.fillHeight: true }
                    }
                    MouseArea {
                        id: cardArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var s = win.shell;
                            if (modelData.action === "store") s.launchApp("asir-store");
                            else if (modelData.action === "terminal") s.terminalOpen = true;
                            else s.openSettings(modelData.action);
                        }
                    }
                }
            }
        }

        AsirDeveloperCard {
            visible: win.live
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "You can open this again from Settings > Desktop."
                font.family: AsirTheme.fontFamily
                font.pixelSize: 11
                color: AsirTheme.textMuted
            }
            Item { Layout.fillWidth: true }
            AsirButton {
                text: "Get started"
                primary: true
                onClicked: win.shell.finishWelcome()
            }
        }
    }
}
