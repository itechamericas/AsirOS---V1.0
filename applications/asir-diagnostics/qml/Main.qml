import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 860
    height: 600
    minimumWidth: 660
    minimumHeight: 460
    title: "Asir Diagnostics — AsirOS 1.0"
    color: AsirTheme.canvas

    readonly property var osInfo: diagnostics.state.os || ({})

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
                    text: "Asir Diagnostics"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontDisplay
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: diagnostics.available
                          ? (osInfo.name + " · Kernel " + osInfo.kernel + " · " + osInfo.host)
                          : "Live telemetry from systemd-analyze, systemctl, and journalctl"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontCaption
                    color: AsirTheme.textMuted
                }
            }
            AsirButton {
                text: "Refresh"
                primary: true
                onClicked: diagnostics.refresh()
            }
        }

        AsirSurface {
            Layout.fillWidth: true
            implicitHeight: bootCol.implicitHeight + AsirTheme.spaceLg * 2
            ColumnLayout {
                id: bootCol
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceLg
                spacing: 6
                Text {
                    text: "Boot Timing (systemd-analyze)"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontHeading
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: diagnostics.bootSummary
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 12
                    color: AsirTheme.textSecondary
                }
            }
        }

        AsirSurface {
            Layout.fillWidth: true
            implicitHeight: failedCol.implicitHeight + AsirTheme.spaceLg * 2
            ColumnLayout {
                id: failedCol
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceLg
                spacing: 6
                Text {
                    text: "Failed Systemd Units"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontHeading
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: diagnostics.failedUnits
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 12
                    color: diagnostics.failedUnits === "(none)" ? AsirTheme.success : AsirTheme.warning
                }
            }
        }

        AsirSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceLg
                spacing: 6
                Text {
                    text: "Recent Error Journal Entries (journalctl -p err -n 25)"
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
                        text: diagnostics.recentErrors
                        font.family: AsirTheme.fontMono
                        font.pixelSize: 12
                        color: AsirTheme.textSecondary
                        background: null
                    }
                }
            }
        }
    }
}
