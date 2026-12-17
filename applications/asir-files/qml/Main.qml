import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 960
    height: 600
    minimumWidth: 640
    minimumHeight: 420
    title: "Asir Files — AsirOS 1.0"
    color: AsirTheme.canvas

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
                    text: "Asir Files"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontDisplay
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: files.path + "  ·  " + files.status
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontCaption
                    color: AsirTheme.textMuted
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
            AsirButton { text: "Up"; onClicked: files.up() }
        }

        
        RowLayout {
            Layout.fillWidth: true
            TextField {
                id: folderName
                Layout.fillWidth: true
                placeholderText: "New folder name"
                font.family: AsirTheme.fontFamily
                onAccepted: { files.mkdir(text); text = ""; }
            }
            AsirButton { text: "Create folder"; onClicked: { files.mkdir(folderName.text); folderName.text = ""; } }
        }
        AsirSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            elevated: true
            ListView {
                id: listing
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceSm
                clip: true
                model: files.entries
                delegate: ItemDelegate {
                    required property string name
                    required property string path
                    required property bool dir
                    width: listing.width
                    text: (dir ? "▸  " : "    ") + name
                    font.family: AsirTheme.fontFamily
                    onClicked: files.activate(path, dir)
                }
            }
        }

    }
}
