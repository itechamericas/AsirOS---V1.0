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
    title: "Asir Settings — AsirOS 1.0"
    color: AsirTheme.canvas
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXl
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true
        Text {
            text: "Asir Settings"
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontDisplay
            font.weight: Font.Bold
            color: AsirTheme.textPrimary
        }
        
        RowLayout {
            AsirButton { text: "Refresh"; primary: true; onClicked: settings.refresh() }
            AsirButton { text: "100%"; onClicked: settings.scale("100") }
            AsirButton { text: "150%"; onClicked: settings.scale("150") }
            AsirButton { text: "200%"; onClicked: settings.scale("200") }
            AsirButton { text: "Gestures on"; onClicked: settings.gestures(true) }
            AsirButton { text: "Lock"; onClicked: settings.lock() }
        }
        AsirSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            elevated: true
            Flickable {
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceMd
                contentWidth: width
                contentHeight: body.implicitHeight
                clip: true
                Text {
                    id: body
                    width: parent.width
                    text: settings.displays + "\n\n" + settings.report
                    wrapMode: Text.Wrap
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 12
                    color: AsirTheme.textPrimary
                }
            }
        }

    }
}
