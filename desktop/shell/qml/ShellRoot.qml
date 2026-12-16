import QtQuick
import QtQuick.Layouts
import AsirDesign 1.0

Item {
    id: shellRoot
    width: 1440
    height: 900

    LayoutMirroring.enabled: AsirTheme.isRtl
    LayoutMirroring.childrenInherit: true

    Rectangle {
        anchors.fill: parent
        color: AsirTheme.canvas
    }

    // Top System Bar (ADE Phase 4-5 Foundation — honors >= 36px accessible touch targets)
    AsirSurface {
        id: topBar
        translucent: true
        radius: 0
        border.width: 0
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 44

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: AsirTheme.spaceLg
            anchors.rightMargin: AsirTheme.spaceLg
            spacing: AsirTheme.spaceMd

            Text {
                text: "AsirOS 1.0"
                font.families: AsirTheme.fontFamilies
                font.pixelSize: AsirTheme.fontBody
                font.weight: Font.DemiBold
                color: AsirTheme.textPrimary
            }

            Item { Layout.fillWidth: true }

            AsirButton {
                text: AsirTheme.darkMode ? "Light Mode" : "Dark Mode"
                implicitHeight: 36
                onClicked: AsirTheme.darkMode = !AsirTheme.darkMode
            }
        }
    }

    // Floating Application Dock (ADE Phase 5 Modular Host)
    AsirSurface {
        id: floatingDock
        translucent: true
        elevated: true
        clip: true
        radius: AsirTheme.radiusXl
        height: 60
        width: Math.min(parent.width - 48, dockRow.implicitWidth + AsirTheme.spaceXl * 2)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: AsirTheme.spaceLg
        anchors.horizontalCenter: parent.horizontalCenter

        RowLayout {
            id: dockRow
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - AsirTheme.spaceLg * 2)
            spacing: AsirTheme.spaceMd

            Repeater {
                model: ["Launcher", "Files", "Terminal", "Store", "Settings", "Security"]
                delegate: AsirButton {
                    required property string modelData
                    text: modelData
                    implicitHeight: 40
                    primary: modelData === "Launcher"
                }
            }
        }
    }
}
