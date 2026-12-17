import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 880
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

        Text { text: "Asir Update"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontDisplay; font.weight: Font.Bold; color: AsirTheme.textPrimary }
        RowLayout {
            Layout.fillWidth: true
            Text { text: updates.status; font.family: AsirTheme.fontFamily; color: AsirTheme.textMuted; Layout.fillWidth: true }
            AsirButton { text: "Refresh index"; onClicked: updates.refreshIndex() }
            AsirButton { text: "Check"; onClicked: updates.check() }
            AsirButton { text: "Upgrade"; primary: true; onClicked: updates.upgrade() }
        }
        RowLayout {
            Layout.fillWidth: true
            TextField { id: pkg; Layout.fillWidth: true; placeholderText: "Package name for changelog"; font.family: AsirTheme.fontFamily; onAccepted: updates.changelog(text) }
            AsirButton { text: "Changelog"; onClicked: updates.changelog(pkg.text) }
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
