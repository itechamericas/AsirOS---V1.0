import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 900
    height: 560
    minimumWidth: 640
    minimumHeight: 420
    title: "Asir Terminal — AsirOS 1.0"
    color: AsirTheme.canvas

    Component.onCompleted: term.start(100, 28)
    onClosing: term.stop()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceLg
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        Text {
            text: term.running ? "Ubuntu login shell" : "Shell stopped"
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontCaption
            color: AsirTheme.textMuted
        }

        AsirSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            elevated: true
            Flickable {
                id: flick
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceMd
                contentWidth: width
                contentHeight: screen.implicitHeight
                clip: true
                Text {
                    id: screen
                    width: flick.width
                    text: term.output
                    wrapMode: Text.Wrap
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 13
                    color: AsirTheme.textPrimary
                    onTextChanged: flick.contentY = Math.max(0, flick.contentHeight - flick.height)
                }
            }
        }

        TextField {
            Layout.fillWidth: true
            enabled: term.running
            placeholderText: "Type a command and press Enter"
            font.family: AsirTheme.fontMono
            font.pixelSize: 13
            onAccepted: { term.sendText(text + "\n"); text = ""; }
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Up) { term.sendKey("up"); event.accepted = true; }
                else if (event.key === Qt.Key_Down) { term.sendKey("down"); event.accepted = true; }
                else if (event.key === Qt.Key_Tab) { term.sendKey("tab"); event.accepted = true; }
                else if (event.key === Qt.Key_C && (event.modifiers & Qt.ControlModifier)) {
                    term.sendKey("ctrl-c"); event.accepted = true;
                }
            }
        }
    }
}
