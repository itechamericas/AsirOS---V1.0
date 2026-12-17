import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 820
    height: 540
    minimumWidth: 640
    minimumHeight: 420
    title: "Asir Connect — AsirOS 1.0"
    color: AsirTheme.canvas

    readonly property var netInfo: connect.state.net || ({})

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceLg
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: "Asir Connect"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontDisplay
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: connect.available
                          ? ("NetworkManager · " + (netInfo.state || "unknown") + " · IP " + (netInfo.ip || "none"))
                          : "Live NetworkManager status via nmcli"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontCaption
                    color: AsirTheme.textMuted
                }
            }
            AsirButton {
                text: connect.wifiRadio === "enabled" ? "Disable Wi-Fi" : "Enable Wi-Fi"
                onClicked: connect.toggleWifi()
            }
            AsirButton {
                text: "Refresh"
                primary: true
                onClicked: connect.refresh()
            }
        }

        AsirSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceLg
                spacing: 8
                Text {
                    text: "Network Devices (nmcli device)"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontHeading
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    TextArea {
                        readOnly: true
                        wrapMode: TextEdit.Wrap
                        text: connect.devices
                        font.family: AsirTheme.fontMono
                        font.pixelSize: 12
                        color: AsirTheme.textSecondary
                        background: null
                    }
                }
            }
        }

        AsirSurface {
            Layout.fillWidth: true
            implicitHeight: connCol.implicitHeight + AsirTheme.spaceLg * 2
            ColumnLayout {
                id: connCol
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceLg
                spacing: 6
                Text {
                    text: "Active Connections (nmcli connection show --active)"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontHeading
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: connect.connections
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 12
                    color: AsirTheme.textSecondary
                }
            }
        }
    }
}
