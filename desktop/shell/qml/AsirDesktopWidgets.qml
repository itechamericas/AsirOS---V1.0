// AsirOS 1.0 — desktop widgets: a large clock and a live system glance (Settings > Desktop).
import QtQuick
import QtQuick.Layouts
import AsirDesign 1.0

ColumnLayout {
    id: widgets
    required property var shell
    spacing: 18

    // Clock
    ColumnLayout {
        spacing: 0
        Text {
            text: Qt.formatTime(widgets.shell.now, "HH:mm")
            font.family: AsirTheme.fontFamily
            font.pixelSize: 86
            font.weight: Font.Thin
            font.features: { "tnum": 1 }
            color: AsirTheme.textPrimary
            style: Text.Raised
            styleColor: AsirTheme.darkMode ? "#40000000" : "#40FFFFFF"
        }
        Text {
            Layout.leftMargin: 4
            text: Qt.formatDate(widgets.shell.now, "dddd, d MMMM")
            font.family: AsirTheme.fontFamily
            font.pixelSize: 18
            font.weight: Font.Medium
            color: AsirTheme.textSecondary
        }
    }

    // System glance
    AsirGlass {
        Layout.preferredWidth: 300
        Layout.preferredHeight: 104
        radius: AsirTheme.radiusXl
        subtle: true

        component Meter: ColumnLayout {
            property string label: ""
            property real value: 0      // 0..1
            property string text: ""
            spacing: 6
            Layout.fillWidth: true
            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 52
                implicitHeight: 52
                Canvas {
                    id: ring
                    anchors.fill: parent
                    property real v: Math.max(0, Math.min(1, parent.parent.value))
                    property color tint: AsirTheme.accent
                    property color track: AsirTheme.glassBorderSubtle
                    onVChanged: requestPaint()
                    onTintChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.reset();
                        var c = width / 2, r = c - 4;
                        ctx.lineWidth = 5;
                        ctx.lineCap = "round";
                        ctx.strokeStyle = track;
                        ctx.beginPath(); ctx.arc(c, c, r, 0, 2 * Math.PI); ctx.stroke();
                        ctx.strokeStyle = tint;
                        ctx.beginPath(); ctx.arc(c, c, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * v); ctx.stroke();
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.parent.text
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: AsirTheme.textPrimary
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: parent.label
                font.family: AsirTheme.fontFamily
                font.pixelSize: 11
                color: AsirTheme.textMuted
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8
            Meter { label: "CPU"; value: widgets.shell.sys.cpuPercent / 100; text: Math.round(widgets.shell.sys.cpuPercent) + "%" }
            Meter { label: "Memory"; value: widgets.shell.sys.memoryPercent / 100; text: Math.round(widgets.shell.sys.memoryPercent) + "%" }
            Meter { label: "Disk"; value: widgets.shell.ubuntu.diskPct; text: Math.round(widgets.shell.ubuntu.diskPct * 100) + "%" }
        }
    }
}
