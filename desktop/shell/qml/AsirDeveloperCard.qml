// AsirOS 1.0 — "Meet the developer": the person behind AsirOS, with links to reach him.
// One component, used by the live welcome, the live lock screen and Settings > About, so the
// details are kept in one place.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

Rectangle {
    id: card

    readonly property string developerName: "Nesar Asir"
    readonly property string developerRole: "Engineer · Founder and developer of AsirOS"
    readonly property string email: "n.asir@it-americas.com"
    readonly property string linkedInUrl: "https://www.linkedin.com/in/nesar-asir-714b25183"
    readonly property string gitHubUrl: "https://github.com/nesar315?tab=overview&from=2026-11-01&to=2026-11-30"

    // Emitted when a link is clicked, before it opens (the live lock screen unlocks first).
    signal linkActivated(string url)

    // Short line under the name, e.g. why the card is shown.
    property string blurb: "AsirOS is designed and built by Nesar Asir: a secure, Wayland-native desktop on Ubuntu LTS."

    implicitWidth: 560
    implicitHeight: content.implicitHeight + 36
    radius: AsirTheme.radiusLg
    color: AsirTheme.surface
    border.width: 1
    border.color: AsirTheme.borderSubtle

    RowLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 18
        spacing: 18

        // Monogram avatar in the accent color.
        Rectangle {
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: 64
            Layout.preferredHeight: 64
            radius: 32
            gradient: Gradient {
                GradientStop { position: 0.0; color: AsirTheme.accentHover }
                GradientStop { position: 1.0; color: AsirTheme.accent }
            }
            Text {
                anchors.centerIn: parent
                text: "NA"
                font.family: AsirTheme.fontFamily
                font.pixelSize: 24
                font.weight: Font.Bold
                color: AsirTheme.textOnAccent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: "Meet the developer"
                font.family: AsirTheme.fontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
                font.capitalization: Font.AllUppercase
                color: AsirTheme.accent
            }
            Text {
                text: card.developerName
                font.family: AsirTheme.fontFamily
                font.pixelSize: 20
                font.weight: Font.DemiBold
                color: AsirTheme.textPrimary
            }
            Text {
                text: card.developerRole
                font.family: AsirTheme.fontFamily
                font.pixelSize: 13
                color: AsirTheme.textSecondary
            }
            Text {
                Layout.fillWidth: true
                Layout.topMargin: 4
                visible: card.blurb !== ""
                text: card.blurb
                wrapMode: Text.WordWrap
                font.family: AsirTheme.fontFamily
                font.pixelSize: 12
                color: AsirTheme.textMuted
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 8
                spacing: 8

                Repeater {
                    model: [
                        { label: card.email,  icon: "mail-message", url: "mailto:" + card.email },
                        { label: "LinkedIn",  icon: "im-user",      url: card.linkedInUrl },
                        { label: "GitHub",    icon: "code-context", url: card.gitHubUrl }
                    ]
                    delegate: Rectangle {
                        id: chip
                        required property var modelData
                        implicitWidth: chipRow.implicitWidth + 24
                        implicitHeight: 32
                        radius: 16
                        color: chipArea.containsMouse ? AsirTheme.accentSoft : "transparent"
                        border.width: 1
                        border.color: chipArea.containsMouse ? AsirTheme.accent : AsirTheme.border
                        Behavior on color { ColorAnimation { duration: AsirTheme.durationFast } }
                        Accessible.role: Accessible.Link
                        Accessible.name: modelData.label

                        RowLayout {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon {
                                Layout.preferredWidth: 16
                                Layout.preferredHeight: 16
                                isMask: true
                                color: AsirTheme.accent
                                source: chip.modelData.icon
                            }
                            Text {
                                text: chip.modelData.label
                                font.family: AsirTheme.fontFamily
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                font.underline: chipArea.containsMouse
                                color: AsirTheme.accent
                            }
                        }
                        MouseArea {
                            id: chipArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                card.linkActivated(chip.modelData.url);
                                Qt.openUrlExternally(chip.modelData.url);
                            }
                        }
                    }
                }
            }
        }
    }
}
