import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 980
    height: 620
    minimumWidth: 680
    minimumHeight: 440
    title: "Asir Files — AsirOS 1.0"
    color: AsirTheme.canvas

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceMd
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
                    elide: Text.ElideMiddle
                    Layout.fillWidth: true
                }
            }
            AsirButton { text: "Home"; onClicked: files.home() }
            AsirButton { text: "Up"; onClicked: files.up() }
            AsirButton {
                text: files.showHidden ? "Hide dotfiles" : "Show dotfiles"
                onClicked: files.showHidden = !files.showHidden
            }
        }

        RowLayout {
            Layout.fillWidth: true
            TextField {
                id: nameInput
                Layout.fillWidth: true
                placeholderText: "New folder or rename selected item"
                font.family: AsirTheme.fontFamily
                onAccepted: { files.mkdir(text); text = ""; }
            }
            AsirButton { text: "New folder"; onClicked: { files.mkdir(nameInput.text); nameInput.text = ""; } }
            AsirButton { text: "Rename"; enabled: files.selectedPath.length > 0; onClicked: { files.renameSelected(nameInput.text); nameInput.text = ""; } }
            AsirButton { text: "Duplicate"; enabled: files.selectedPath.length > 0; onClicked: files.copySelected() }
            AsirButton { text: "Trash"; enabled: files.selectedPath.length > 0; onClicked: files.trashSelected() }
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
                    required property string size
                    width: listing.width
                    highlighted: files.selectedPath === path
                    contentItem: RowLayout {
                        spacing: 12
                        Text {
                            text: (dir ? "▸  " : "    ") + name
                            font.family: AsirTheme.fontFamily
                            color: AsirTheme.textPrimary
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                        Text {
                            text: size
                            font.family: AsirTheme.fontMono
                            font.pixelSize: 12
                            color: AsirTheme.textMuted
                        }
                    }
                    onClicked: files.selectedPath = path
                    onDoubleClicked: files.activate(path, dir)
                }
            }
        }
    }
}
