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
    title: "Asir Monitor — AsirOS 1.0"
    color: AsirTheme.canvas

    readonly property var osInfo: monitor.state.os || ({})
    readonly property var cpu: monitor.state.cpu || ({})
    readonly property var mem: monitor.state.mem || ({})
    readonly property var disk: monitor.state.disk || ({})
    readonly property var gfx: monitor.state.graphics || ({})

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
                    text: "Asir Monitor"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontDisplay
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: monitor.available
                          ? (osInfo.name + " · Kernel " + osInfo.kernel + " · " + osInfo.host)
                          : "Live telemetry unavailable (/usr/libexec/asiros-system not reachable)"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontCaption
                    color: AsirTheme.textMuted
                }
            }
            AsirButton {
                text: "Refresh"
                primary: true
                onClicked: monitor.refresh()
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: AsirTheme.spaceMd
            rowSpacing: AsirTheme.spaceMd

            AsirSurface {
                Layout.fillWidth: true
                implicitHeight: 130
                elevated: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AsirTheme.spaceLg
                    Text { text: "CPU Load"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontCaption; color: AsirTheme.textMuted }
                    Text {
                        text: monitor.available ? (Math.round((cpu.pct || 0) * 100) + "%") : "—"
                        font.family: AsirTheme.fontFamily; font.pixelSize: 28; font.weight: Font.Bold; color: AsirTheme.accent
                    }
                    Text {
                        text: monitor.available ? ("Load " + (cpu.load1 || 0) + " · " + (cpu.cores || 0) + " cores") : ""
                        font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontCaption; color: AsirTheme.textSecondary
                    }
                }
            }

            AsirSurface {
                Layout.fillWidth: true
                implicitHeight: 130
                elevated: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AsirTheme.spaceLg
                    Text { text: "Memory"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontCaption; color: AsirTheme.textMuted }
                    Text {
                        text: monitor.available ? (Math.round((mem.pct || 0) * 100) + "%") : "—"
                        font.family: AsirTheme.fontFamily; font.pixelSize: 28; font.weight: Font.Bold; color: AsirTheme.success
                    }
                    Text {
                        text: monitor.available ? (Math.round((mem.total_kb || 0) / 1024) + " MiB total") : ""
                        font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontCaption; color: AsirTheme.textSecondary
                    }
                }
            }

            AsirSurface {
                Layout.fillWidth: true
                implicitHeight: 130
                elevated: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AsirTheme.spaceLg
                    Text { text: "Root Disk"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontCaption; color: AsirTheme.textMuted }
                    Text {
                        text: monitor.available ? (Math.round((disk.pct || 0) * 100) + "%") : "—"
                        font.family: AsirTheme.fontFamily; font.pixelSize: 28; font.weight: Font.Bold; color: AsirTheme.warning
                    }
                    Text {
                        text: monitor.available ? (Math.round((disk.total_b || 0) / (1024 * 1024 * 1024)) + " GiB total") : ""
                        font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontCaption; color: AsirTheme.textSecondary
                    }
                }
            }
        }

        AsirSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            elevated: true
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceLg
                spacing: AsirTheme.spaceSm
                Text { text: "Graphics & Session"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontHeading; font.weight: Font.DemiBold; color: AsirTheme.textPrimary }
                Text {
                    text: monitor.available
                          ? ("Tier: " + (gfx.tier || "unknown") + " · Virtualization: " + (gfx.virt || "unknown") + " · Software rendering: " + (gfx.softwareRendering ? "Yes" : "No"))
                          : "No data"
                    font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontBody; color: AsirTheme.textSecondary
                }
                Text {
                    text: monitor.available
                          ? ("Session: " + (osInfo.session || "unknown") + " · Power profile: " + (monitor.state.powerProfile || "unknown"))
                          : ""
                    font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontBody; color: AsirTheme.textSecondary
                }
                Item { Layout.fillHeight: true }
            }
        }
    }
}
