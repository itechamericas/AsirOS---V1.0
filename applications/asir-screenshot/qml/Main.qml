import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 860
    height: 580
    minimumWidth: 640
    minimumHeight: 420
    title: "Asir Screenshot — AsirOS 1.0"
    color: AsirTheme.canvas
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true
        Text {
            text: "Asir Screenshot"
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontDisplay
            font.weight: Font.Bold
            color: AsirTheme.textPrimary
        }
        
        Text { text: shot.status; wrapMode: Text.WordWrap; Layout.fillWidth: true; font.family: AsirTheme.fontFamily; color: AsirTheme.textSecondary }
        RowLayout {
            AsirButton { text: "Capture screen"; primary: true; onClicked: shot.capture() }
            AsirButton { text: "Record screen"; onClicked: shot.record() }
            AsirButton { text: "Stop recording"; onClicked: shot.stopRecord() }
        }

    }
}
