import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 960
    height: 620
    minimumWidth: 680
    minimumHeight: 440
    title: "Asir Settings — AsirOS Fusion"
    color: AsirTheme.canvas

    property string activeCategory: "atmosphere"
    property string searchText: ""

    readonly property var categories: [
        { id: "atmosphere", label: "Asir Atmosphere", keys: "theme fusion light midnight aurora graphite adaptive wallpaper easy mode" },
        { id: "display",    label: "Display & Scaling", keys: "display monitor resolution scale hidpi fractional" },
        { id: "input",      label: "Input & Accessibility", keys: "touchpad gesture accessibility easy mode motion contrast" },
        { id: "system",     label: "System & Diagnostics", keys: "system report lock kernel hardware" }
    ]

    RowLayout {
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceLg
        spacing: AsirTheme.spaceMd
        LayoutMirroring.enabled: AsirTheme.isRtl
        LayoutMirroring.childrenInherit: true

        // Categorized searchable sidebar
        AsirSurface {
            Layout.preferredWidth: 240
            Layout.fillHeight: true
            radius: AsirTheme.radiusLg

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceMd
                spacing: AsirTheme.spaceSm

                Text {
                    text: "Asir Settings"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontTitle
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                }

                AsirSearchField {
                    Layout.fillWidth: true
                    placeholderText: "Search settings..."
                    onTextChanged: win.searchText = text.trim().toLowerCase()
                }

                Repeater {
                    model: win.categories.filter(function (c) {
                        return win.searchText === "" || c.label.toLowerCase().indexOf(win.searchText) !== -1 || c.keys.indexOf(win.searchText) !== -1;
                    })
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: AsirTheme.minControlHeight
                        radius: AsirTheme.radiusMd
                        color: win.activeCategory === modelData.id ? AsirTheme.accentSoft : "transparent"
                        border.width: win.activeCategory === modelData.id ? 1 : 0
                        border.color: AsirTheme.accent

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            text: modelData.label
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: AsirTheme.fontBody
                            font.weight: win.activeCategory === modelData.id ? Font.DemiBold : Font.Normal
                            color: AsirTheme.textPrimary
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.activeCategory = modelData.id
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }

        // Content surface
        AsirSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            elevated: true
            radius: AsirTheme.radiusLg

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceXl
                spacing: AsirTheme.spaceMd

                // Atmosphere page
                ColumnLayout {
                    visible: win.activeCategory === "atmosphere"
                    Layout.fillWidth: true
                    spacing: AsirTheme.spaceMd

                    Text { text: "Asir Atmosphere — Fusion Themes"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontTitle; font.weight: Font.DemiBold; color: AsirTheme.textPrimary }

                    Flow {
                        Layout.fillWidth: true
                        spacing: AsirTheme.spaceSm
                        Repeater {
                            model: AsirTheme.officialThemes
                            delegate: AsirButton {
                                required property var modelData
                                text: modelData.name
                                primary: AsirTheme.themeId === modelData.id
                                onClicked: AsirTheme.setTheme(modelData.id)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Asir Easy Mode (Larger controls & clear labels)"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontBody; color: AsirTheme.textPrimary; Layout.fillWidth: true }
                        AsirToggle { checked: AsirTheme.easyMode; onToggled: AsirTheme.easyMode = checked }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Reduced Motion"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontBody; color: AsirTheme.textPrimary; Layout.fillWidth: true }
                        AsirToggle { checked: AsirTheme.reducedMotion; onToggled: AsirTheme.reducedMotion = checked }
                    }
                }

                // Display & Scaling page
                ColumnLayout {
                    visible: win.activeCategory === "display"
                    Layout.fillWidth: true
                    spacing: AsirTheme.spaceMd

                    Text { text: "Display & HiDPI Scaling"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontTitle; font.weight: Font.DemiBold; color: AsirTheme.textPrimary }
                    RowLayout {
                        spacing: AsirTheme.spaceSm
                        AsirButton { text: "100%"; onClicked: settings.scale("100") }
                        AsirButton { text: "125%"; onClicked: settings.scale("125") }
                        AsirButton { text: "150%"; onClicked: settings.scale("150") }
                        AsirButton { text: "200%"; onClicked: settings.scale("200") }
                        AsirButton { text: "Refresh Displays"; primary: true; onClicked: settings.refresh() }
                    }
                }

                // Input & Accessibility page
                ColumnLayout {
                    visible: win.activeCategory === "input"
                    Layout.fillWidth: true
                    spacing: AsirTheme.spaceMd

                    Text { text: "Input & Accessibility"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontTitle; font.weight: Font.DemiBold; color: AsirTheme.textPrimary }
                    RowLayout {
                        spacing: AsirTheme.spaceSm
                        AsirButton { text: "Enable Touchpad Gestures"; primary: true; onClicked: settings.gestures(true) }
                        AsirButton { text: "Disable Gestures"; onClicked: settings.gestures(false) }
                        AsirButton { text: "Lock Session"; onClicked: settings.lock() }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "High Contrast Borders"; font.family: AsirTheme.fontFamily; font.pixelSize: AsirTheme.fontBody; color: AsirTheme.textPrimary; Layout.fillWidth: true }
                        AsirToggle { checked: AsirTheme.highContrast; onToggled: AsirTheme.highContrast = checked }
                    }
                }

                // Live Linux hardware/display readout
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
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
                        color: AsirTheme.textSecondary
                    }
                }
            }
        }
    }
}
