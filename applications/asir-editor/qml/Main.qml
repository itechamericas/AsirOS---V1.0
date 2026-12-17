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
    title: "Asir Editor — AsirOS 1.0"
    color: AsirTheme.canvas
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true
        Text {
            text: "Asir Editor"
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontDisplay
            font.weight: Font.Bold
            color: AsirTheme.textPrimary
        }
        
        Text { text: editor.status + (editor.path.length ? "  ·  " + editor.path : ""); font.family: AsirTheme.fontFamily; color: AsirTheme.textMuted; font.pixelSize: AsirTheme.fontCaption }
        RowLayout {
            Layout.fillWidth: true
            TextField { id: path; Layout.fillWidth: true; placeholderText: "/home/asir/notes.txt"; font.family: AsirTheme.fontFamily }
            AsirButton { text: "Open"; onClicked: editor.openPath(path.text) }
            AsirButton { text: "Save"; primary: true; onClicked: editor.saveAs(path.text) }
        }
        AsirSurface {
            Layout.fillWidth: true; Layout.fillHeight: true; elevated: true
            Flickable {
                anchors.fill: parent; anchors.margins: 4; clip: true
                contentWidth: width; contentHeight: Math.max(height, area.implicitHeight)
                TextArea {
                    id: area
                    width: parent.width
                    wrapMode: TextEdit.Wrap
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 14
                    color: AsirTheme.textPrimary
                    text: editor.text
                    onTextChanged: if (text !== editor.text) editor.text = text
                    background: null
                }
            }
        }

    }
}
