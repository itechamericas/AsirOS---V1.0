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

    FontMetrics {
        id: termMetrics
        font.family: AsirTheme.fontMono
        font.pixelSize: 13
    }

    function computeCols() {
        var cw = Math.max(6, termMetrics.averageCharacterWidth);
        return Math.max(40, Math.floor(termFlick.width / cw));
    }

    function computeRows() {
        var rh = Math.max(12, termMetrics.lineSpacing);
        return Math.max(10, Math.floor(termFlick.height / rh));
    }

    function syncSize() {
        if (visible && termFlick.width > 0 && termFlick.height > 0)
            term.resize(computeCols(), computeRows());
    }

    onVisibleChanged: {
        if (visible) {
            term.start(computeCols(), computeRows());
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
        onWidthChanged: terminalWin.syncSize()
        onHeightChanged: terminalWin.syncSize()

        TextEdit {
            id: termText
            width: termFlick.width
            text: terminalWin.term.output
            readOnly: true
            activeFocusOnPress: false
            selectByMouse: false
            textFormat: TextEdit.PlainText
            wrapMode: terminalWin.term.alternateScreen ? TextEdit.NoWrap : TextEdit.WrapAnywhere
            font.family: AsirTheme.fontMono
            font.pixelSize: 13
            color: AsirTheme.darkMode ? "#E2E8F0" : "#0F172A"
            onTextChanged: Qt.callLater(function () {
                if (terminalWin.term.alternateScreen)
                    termFlick.contentY = 0;
                else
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
                if (event.key >= Qt.Key_A && event.key <= Qt.Key_Z) {
                    name = "ctrl-" + String.fromCharCode(97 + (event.key - Qt.Key_A));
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
                case Qt.Key_Insert: name = "insert"; break;
                case Qt.Key_PageUp: name = "pageup"; break;
                case Qt.Key_PageDown: name = "pagedown"; break;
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
