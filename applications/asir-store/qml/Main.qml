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
    title: "Asir Store — AsirOS Fusion"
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
                    text: "Asir Store"
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: AsirTheme.fontDisplay
                    font.weight: Font.Bold
                    color: AsirTheme.textPrimary
                }
                Text {
                    text: "Verified APT, DPKG, and Flatpak software — native Linux package signing preserved · " + store.status
                    font.family: AsirTheme.fontFamily
                    color: AsirTheme.textMuted
                    font.pixelSize: AsirTheme.fontCaption
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: AsirTheme.spaceSm
            AsirSearchField {
                id: q
                Layout.fillWidth: true
                placeholderText: "Search APT or Flatpak packages (e.g. vlc, gimp, git)"
                onAccepted: store.search(text)
            }
            AsirButton { text: "Search"; primary: true; onClicked: store.search(q.text) }
            AsirButton { text: "Install"; enabled: q.text.trim().length > 0; onClicked: store.install(q.text) }
            AsirButton { text: "Remove"; enabled: q.text.trim().length > 0; onClicked: store.remove(q.text) }
            AsirButton { text: "Installed (DPKG)"; onClicked: store.installed() }
            AsirButton { text: "Flatpak"; onClicked: store.flatpaks() }
        }

        AsirSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            elevated: true

            AsirEmptyState {
                anchors.centerIn: parent
                width: parent.width - 32
                visible: store.results.trim().length === 0
                iconText: "⊞"
                title: "Explore Linux Software"
                subtitle: "Search Ubuntu/Debian APT repositories, inspect installed DPKG packages, or list sandboxed Flatpak apps."
                actionText: "List Installed Packages"
                onActionClicked: store.installed()
            }

            Flickable {
                visible: store.results.trim().length > 0
                anchors.fill: parent
                anchors.margins: AsirTheme.spaceMd
                clip: true
                contentWidth: width
                contentHeight: out.implicitHeight
                Text {
                    id: out
                    width: parent.width
                    text: store.results
                    wrapMode: Text.Wrap
                    font.family: AsirTheme.fontMono
                    font.pixelSize: 12
                    color: AsirTheme.textPrimary
                }
            }
        }
    }
}
