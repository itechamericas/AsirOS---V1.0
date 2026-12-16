import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 900
    height: 600
    minimumWidth: 720
    minimumHeight: 480
    title: "Asir Welcome — AsirOS 1.0"
    color: AsirTheme.canvas

    readonly property var greetings: ({
        "en_US": {
            "heading": "Welcome to AsirOS 1.0",
            "subtitle": "Modern, secure, high-performance GNU/Linux with Asir Desktop Environment."
        },
        "fa_IR": {
            "heading": "به AsirOS 1.0 خوش آمدید",
            "subtitle": "سیستم‌عامل مدرن، امن و پرسرعت گنو/لینوکس با محیط میزکار اسیر."
        },
        "fa_AF": {
            "heading": "به AsirOS 1.0 خوش آمدید",
            "subtitle": "سیستم‌عامل مدرن، مصون و پرسرعت گنو/لینوکس با محیط میزکار اسیر."
        },
        "ar_SA": {
            "heading": "مرحبًا بك في AsirOS 1.0",
            "subtitle": "نظام تشغيل جنو/لينكس حديث وآمن وعالي الأداء مع بيئة سطح المكتب أسير."
        }
    })

    readonly property var currentGreeting: win.greetings[AsirTheme.activeLocale] || win.greetings["en_US"]

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceXxl
        spacing: AsirTheme.spaceXl

        // Attached to QQuickItem (ColumnLayout), not ApplicationWindow, per Qt 6 LayoutMirroring rules
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        AsirSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            elevated: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceXxl
                spacing: AsirTheme.spaceLg

                Text {
                    text: win.currentGreeting.heading
                    font.families: AsirTheme.fontFamilies
                    font.pixelSize: AsirTheme.fontDisplay
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }

                Text {
                    text: win.currentGreeting.subtitle
                    font.families: AsirTheme.fontFamilies
                    font.pixelSize: AsirTheme.fontHeading
                    color: AsirTheme.textSecondary
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    spacing: AsirTheme.spaceMd

                    AsirButton {
                        text: AsirTheme.darkMode ? "Switch to Light (Dawn)" : "Switch to Dark (Night)"
                        primary: true
                        onClicked: AsirTheme.darkMode = !AsirTheme.darkMode
                    }

                    AsirButton {
                        text: AsirTheme.reducedMotion ? "Motion: Reduced" : "Motion: Standard"
                        onClicked: AsirTheme.reducedMotion = !AsirTheme.reducedMotion
                    }
                }

                RowLayout {
                    spacing: AsirTheme.spaceSm

                    Repeater {
                        model: [
                            { "code": "en_US", "label": "English (LTR)" },
                            { "code": "fa_IR", "label": "فارسی (RTL)" },
                            { "code": "fa_AF", "label": "دری (RTL)" },
                            { "code": "ar_SA", "label": "العربية (RTL)" }
                        ]
                        delegate: AsirButton {
                            required property var modelData
                            text: modelData.label
                            primary: AsirTheme.activeLocale === modelData.code
                            onClicked: AsirTheme.activeLocale = modelData.code
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }
    }
}
