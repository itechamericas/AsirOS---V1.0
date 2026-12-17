// AsirOS 1.0 — Terminal: the user's real Ubuntu login shell (TerminalSession, a PTY running
// $SHELL -l) in an ordinary window, so KWin moves, tiles, minimizes and Alt+Tabs it like any
// application. The PTY session and key handling are the ones from ShellRoot.qml.
import QtQuick
import QtQuick.Window
import AsirDesign 1.0

Window {
    id: terminalWin
    required property var shell
    readonly property var term: shell.term

    transientParent: null
    visible: shell.terminalOpen
    width: 900
    height: 560
    minimumWidth: 480
    minimumHeight: 280
    title: "Terminal — " + shell.sys.userName + "@" + shell.sys.hostname
    color: AsirTheme.darkMode ? "#0B1020" : "#F8FAFC"

    // Closing the window with the title-bar button hides it; the shell keeps running.
    onClosing: function (close) {
        close.accepted = false;
        terminalWin.shell.terminalOpen = false;
    }

    onVisibleChanged: {
        if (visible) {
            term.start(Math.max(40, Math.floor(termFlick.width / 8)), Math.max(10, Math.floor(termFlick.height / 17)));
            keyTarget.forceActiveFocus();
        }
    }

    Flickable {
        id: termFlick
        anchors.fill: parent
        anchors.margins: 14
        clip: true
        contentWidth: width
        contentHeight: termText.paintedHeight
        boundsBehavior: Flickable.StopAtBounds

        TextEdit {
            id: termText
            width: termFlick.width
            text: terminalWin.term.output
            readOnly: true
            activeFocusOnPress: false
            selectByMouse: false
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.WrapAnywhere
            font.family: AsirTheme.fontMono
            font.pixelSize: 13
            color: AsirTheme.darkMode ? "#E2E8F0" : "#0F172A"
            onTextChanged: Qt.callLater(function () {
                termFlick.contentY = Math.max(0, termFlick.contentHeight - termFlick.height);
            })
        }
    }

    // Click anywhere to focus the terminal; the click still reaches the flickable.
    MouseArea {
        anchors.fill: parent
        propagateComposedEvents: true
        onPressed: function (mouse) {
            keyTarget.forceActiveFocus();
            mouse.accepted = false;
        }
    }

    // Keyboard sink: forwards keys to the shell's pseudo-terminal.
    Item {
        id: keyTarget
        anchors.fill: parent
        focus: true

        Keys.onPressed: function (event) {
            var name = "";
            if (event.modifiers & Qt.ControlModifier) {
                switch (event.key) {
                case Qt.Key_A: name = "ctrl-a"; break;
                case Qt.Key_C: name = "ctrl-c"; break;
                case Qt.Key_D: name = "ctrl-d"; break;
                case Qt.Key_E: name = "ctrl-e"; break;
                case Qt.Key_K: name = "ctrl-k"; break;
                case Qt.Key_L: name = "ctrl-l"; break;
                case Qt.Key_U: name = "ctrl-u"; break;
                case Qt.Key_W: name = "ctrl-w"; break;
                case Qt.Key_Z: name = "ctrl-z"; break;
                }
            } else {
                switch (event.key) {
                case Qt.Key_Return:
                case Qt.Key_Enter: name = "enter"; break;
                case Qt.Key_Backspace: name = "backspace"; break;
                case Qt.Key_Tab: name = "tab"; break;
                case Qt.Key_Escape: name = "escape"; break;
                case Qt.Key_Up: name = "up"; break;
                case Qt.Key_Down: name = "down"; break;
                case Qt.Key_Left: name = "left"; break;
                case Qt.Key_Right: name = "right"; break;
                case Qt.Key_Home: name = "home"; break;
                case Qt.Key_End: name = "end"; break;
                case Qt.Key_Delete: name = "delete"; break;
                }
            }
            if (name !== "") {
                terminalWin.term.sendKey(name);
                event.accepted = true;
            } else if (event.text && event.text.length > 0 && !(event.modifiers & Qt.ControlModifier)) {
                terminalWin.term.sendText(event.text);
                event.accepted = true;
            }
        }
    }
}
