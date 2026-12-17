import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 900
    height: 580
    minimumWidth: 640
    minimumHeight: 420
    title: "Asir Disks — AsirOS 1.0"
    color: AsirTheme.canvas

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        RowLayout {
            Layout.fillWidth: true
            Text { text: "Asir Disks"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontDisplay; font.weight: Font.Bold; color: AsirTheme.textPrimary; Layout.fillWidth: true }
            AsirButton { text: "Refresh"; primary: true; onClicked: disks.refresh() }
        }
        Text { text: disks.status; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontCaption; color: AsirTheme.textMuted }
        RowLayout {
            Layout.fillWidth: true
            TextField { id: dev; Layout.fillWidth: true; placeholderText: "/dev/sdb1"; font.family: AsirTheme.fontMono }
            AsirButton { text: "Mount"; onClicked: disks.mountDevice(dev.text) }
            AsirButton { text: "Unmount"; onClicked: disks.unmountDevice(dev.text) }
        }
        AsirSurface {
            Layout.fillWidth: true; Layout.fillHeight: true; elevated: true
            Flickable {
                anchors.fill: parent; anchors.margins: AsirTheme.spaceMd; clip: true
                contentWidth: width; contentHeight: out.implicitHeight
                Text { id: out; width: parent.width; text: disks.report; wrapMode: Text.Wrap; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
            }
        }
    }
}
