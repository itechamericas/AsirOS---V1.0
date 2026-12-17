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
    title: "Asir Store — AsirOS 1.0"
    color: AsirTheme.canvas

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        Text { text: "Asir Store"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontDisplay; font.weight: Font.Bold; color: AsirTheme.textPrimary }
        Text { text: store.status; font.family: AsirTheme.fontFamily; color: AsirTheme.textMuted; font.pixelSize: AsirTheme.fontCaption }
        RowLayout {
            Layout.fillWidth: true
            TextField { id: q; Layout.fillWidth: true; placeholderText: "Package name"; font.family: AsirTheme.fontFamily; onAccepted: store.search(text) }
            AsirButton { text: "Search"; primary: true; onClicked: store.search(q.text) }
            AsirButton { text: "Install"; onClicked: store.install(q.text) }
            AsirButton { text: "Remove"; onClicked: store.remove(q.text) }
            AsirButton { text: "Installed"; onClicked: store.installed() }
            AsirButton { text: "Flatpak"; onClicked: store.flatpaks() }
        }
        AsirSurface {
            Layout.fillWidth: true; Layout.fillHeight: true; elevated: true
            Flickable {
                anchors.fill: parent; anchors.margins: AsirTheme.spaceMd; clip: true
                contentWidth: width; contentHeight: out.implicitHeight
                Text { id: out; width: parent.width; text: store.results; wrapMode: Text.Wrap; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
            }
        }
    }
}
