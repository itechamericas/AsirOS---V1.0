import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 440
    height: 600
    minimumWidth: 360
    minimumHeight: 500
    title: "Asir Calculator — AsirOS Fusion"
    color: AsirTheme.canvas

    property string expression: ""
    property string displayValue: "0"
    property bool scientific: false

    function appendToken(tok) {
        expression += tok;
        displayValue = expression;
    }

    function backspace() {
        expression = expression.slice(0, -1);
        displayValue = expression.length > 0 ? expression : "0";
    }

    function clearAll() {
        expression = "";
        displayValue = "0";
    }

    function evaluate() {
        var raw = expression.trim();
        if (raw.length === 0) return;
        var safe = raw.replace(/×/g, "*").replace(/÷/g, "/").replace(/π/g, "Math.PI")
                      .replace(/√\(/g, "Math.sqrt(").replace(/sin\(/g, "Math.sin(")
                      .replace(/cos\(/g, "Math.cos(").replace(/tan\(/g, "Math.tan(")
                      .replace(/log\(/g, "Math.log10(");
        if (!/^[0-9\s.+\-*/()%A-Za-z,_]+$/.test(safe)) {
            displayValue = "Invalid";
            return;
        }
        try {
            var val = Function("\"use strict\"; return (" + safe + ");")();
            if (typeof val === "number" && isFinite(val)) {
                var formatted = String(Math.round(val * 1000000000) / 1000000000);
                calc.record(raw + " = " + formatted);
                expression = formatted;
                displayValue = formatted;
            } else {
                displayValue = "Error";
            }
        } catch (e) {
            displayValue = "Error";
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceLg
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Asir Calculator"
                font.family: AsirTheme.fontFamily
                font.pixelSize: AsirTheme.fontTitle
                font.weight: Font.Bold
                color: AsirTheme.textPrimary
                Layout.fillWidth: true
            }
            AsirButton {
                text: win.scientific ? "Standard" : "Scientific"
                onClicked: win.scientific = !win.scientific
            }
            AsirButton {
                text: "Copy"
                onClicked: calc.copyResult(win.displayValue)
            }
        }

        // Display readout
        AsirSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: 96
            elevated: true
            radius: AsirTheme.radiusLg

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceMd
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: win.expression
                    horizontalAlignment: Text.AlignRight
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 13
                    color: AsirTheme.textMuted
                    elide: Text.ElideLeft
                }
                Text {
                    Layout.fillWidth: true
                    text: win.displayValue
                    horizontalAlignment: Text.AlignRight
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                    elide: Text.ElideLeft
                }
            }
        }

        // Optional scientific row
        GridLayout {
            visible: win.scientific
            Layout.fillWidth: true
            columns: 5
            columnSpacing: 6
            rowSpacing: 6
            Repeater {
                model: ["sin(", "cos(", "tan(", "√(", "π"]
                delegate: AsirButton {
                    required property string modelData
                    Layout.fillWidth: true
                    text: modelData
                    onClicked: win.appendToken(modelData)
                }
            }
        }

        // Keypad
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 4
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: [
                    "C", "(", ")", "⌫",
                    "7", "8", "9", "÷",
                    "4", "5", "6", "×",
                    "1", "2", "3", "-",
                    "0", ".", "=", "+"
                ]
                delegate: AsirButton {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: modelData
                    primary: modelData === "="
                    onClicked: {
                        if (modelData === "C") win.clearAll();
                        else if (modelData === "⌫") win.backspace();
                        else if (modelData === "=") win.evaluate();
                        else win.appendToken(modelData);
                    }
                }
            }
        }

        // Recent calculation history
        AsirSurface {
            visible: calc.history.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 84
            radius: AsirTheme.radiusMd

            ListView {
                anchors.fill: parent
                anchors.margins: 8
                clip: true
                model: calc.history
                delegate: Text {
                    required property string modelData
                    width: ListView.view.width
                    text: modelData
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 12
                    color: AsirTheme.textSecondary
                    horizontalAlignment: Text.AlignRight
                }
            }
        }
    }
}
