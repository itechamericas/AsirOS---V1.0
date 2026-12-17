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
    title: "Asir Backup — AsirOS 1.0"
    color: AsirTheme.canvas

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        Text { text: "Asir Backup"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontDisplay; font.weight: Font.Bold; color: AsirTheme.textPrimary }
        Text {
            text: "Back up or restore your home directory with rsync. Excludes .cache and node_modules by default."
            wrapMode: Text.WordWrap; Layout.fillWidth: true
            font.family: AsirTheme.fontFamily; color: AsirTheme.textMuted; font.pixelSize: AsirTheme.fontCaption
        }
        RowLayout {
            Layout.fillWidth: true
            TextField { id: dest; Layout.fillWidth: true; placeholderText: "/home/asir/Backups"; font.family: AsirTheme.fontFamily }
            AsirButton { text: "Dry run"; onClicked: backup.run(dest.text, true, true) }
            AsirButton { text: "Back up"; primary: true; onClicked: backup.run(dest.text, false, true) }
            AsirButton { text: "Restore (dry)"; onClicked: backup.restore(dest.text, true) }
            AsirButton { text: "Restore"; onClicked: backup.restore(dest.text, false) }
        }
        AsirSurface {
            Layout.fillWidth: true; Layout.fillHeight: true; elevated: true
            Flickable {
                anchors.fill: parent; anchors.margins: AsirTheme.spaceMd; clip: true
                contentWidth: width; contentHeight: out.implicitHeight
                Text { id: out; width: parent.width; text: backup.log; wrapMode: Text.Wrap; font.family: AsirTheme.fontMono; font.pixelSize: 12; color: AsirTheme.textPrimary }
            }
        }
    }
}
