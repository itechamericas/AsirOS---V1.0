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
    title: "Asir Update — AsirOS 1.0"
    color: AsirTheme.canvas
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true
        Text {
            text: "Asir Update"
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontDisplay
            font.weight: Font.Bold
            color: AsirTheme.textPrimary
        }
        
        RowLayout {
            Text { text: updates.status; font.family: AsirTheme.fontFamily; color: AsirTheme.textMuted; Layout.fillWidth: true }
            AsirButton { text: "Check"; onClicked: updates.check() }
            AsirButton { text: "Upgrade"; primary: true; onClicked: updates.upgrade() }
        }
        AsirSurface {
            Layout.fillWidth: true; Layout.fillHeight: true; elevated: true
            Flickable {
                anchors.fill: parent; anchors.margins: AsirTheme.spaceMd; clip: true
                contentWidth: width; contentHeight: out.implicitHeight
                Text { id: out; width: parent.width; text: updates.report; wrapMode: Text.Wrap; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
            }
        }

    }
}
