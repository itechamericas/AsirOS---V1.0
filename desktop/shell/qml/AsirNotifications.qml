import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

// AsirOS 1.0 — Phase 5 Notification Center & Accessibility/Motion Controls
// Standalone modular panel that can be embedded in any ADE shell surface.
AsirGlass {
    id: notifPanel

    property ListModel notifications: ListModel {}
    property var service: null
    readonly property int liveCount: service ? service.items.length : notifications.count
    signal closeRequested()

    width: 340
    implicitHeight: Math.min(460, contentCol.implicitHeight + 32)
    radius: AsirTheme.radiusLg
    LayoutMirroring.enabled: AsirTheme.isRtl
    LayoutMirroring.childrenInherit: true
    Accessible.role: Accessible.Pane
    Accessible.name: "Notification Center"

    function push(title, body, appName) {
        if (AsirTheme.doNotDisturb)
            return;
        notifications.insert(0, {
            title: title,
            body: body,
            appName: appName || "AsirOS",
            time: Qt.formatTime(new Date(), "HH:mm")
        });
    }

    function clearAll() {
        notifications.clear();
    }

    ColumnLayout {
        id: contentCol
        anchors.fill: parent
        anchors.margins: AsirTheme.spaceLg
        spacing: AsirTheme.spaceMd

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Notifications"
                font.family: AsirTheme.fontFamily
                font.pixelSize: AsirTheme.fontHeading
                font.weight: Font.DemiBold
                color: AsirTheme.textPrimary
                Layout.fillWidth: true
            }
            AsirButton {
                text: "Clear"
                visible: notifPanel.liveCount > 0
                Accessible.name: "Clear all notifications"
                onClicked: notifPanel.service ? notifPanel.service.clear() : notifPanel.clearAll()
            }
        }

        // Phase 5 quick toggles: Do Not Disturb, Reduced Motion, Auto Theme Schedule
        RowLayout {
            Layout.fillWidth: true
            spacing: AsirTheme.spaceSm
            AsirButton {
                text: AsirTheme.doNotDisturb ? "DND On" : "DND Off"
                Layout.fillWidth: true
                Accessible.name: "Toggle Do Not Disturb"
                onClicked: AsirTheme.doNotDisturb = !AsirTheme.doNotDisturb
            }
            AsirButton {
                text: AsirTheme.reducedMotion ? "Motion Off" : "Motion On"
                Layout.fillWidth: true
                Accessible.name: "Toggle Reduced Motion"
                onClicked: AsirTheme.reducedMotion = !AsirTheme.reducedMotion
            }
            AsirButton {
                text: AsirTheme.autoThemeSchedule ? "Auto Theme" : "Manual Theme"
                Layout.fillWidth: true
                Accessible.name: "Toggle Automatic Light and Dark Schedule"
                onClicked: {
                    AsirTheme.autoThemeSchedule = !AsirTheme.autoThemeSchedule;
                    AsirTheme.applyScheduledTheme(new Date().getHours());
                }
            }
        }

        Text {
            visible: notifPanel.liveCount === 0
            text: AsirTheme.doNotDisturb ? "Do Not Disturb is enabled." : "No new notifications."
            font.family: AsirTheme.fontFamily
            font.pixelSize: AsirTheme.fontCaption
            color: AsirTheme.textMuted
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            Layout.topMargin: AsirTheme.spaceMd
            Layout.bottomMargin: AsirTheme.spaceMd
        }

        ListView {
            visible: notifPanel.liveCount > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(260, contentHeight)
            clip: true
            spacing: AsirTheme.spaceSm
            model: notifPanel.service ? notifPanel.service.items : notifPanel.notifications
            delegate: Rectangle {
                required property var modelData
                readonly property string title: modelData.title || ""
                readonly property string body: modelData.body || ""
                readonly property string appName: modelData.appName || ""
                readonly property string time: modelData.time || ""
                width: ListView.view.width
                implicitHeight: itemCol.implicitHeight + 16
                radius: AsirTheme.radiusSm
                color: AsirTheme.glassFillSubtle
                border.width: 1
                border.color: AsirTheme.glassBorderSubtle
                ColumnLayout {
                    id: itemCol
                    anchors.fill: parent
                    anchors.margins: AsirTheme.spaceSm
                    spacing: 2
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: appName; font.family: AsirTheme.fontFamily; font.pixelSize: 11; color: AsirTheme.accent; Layout.fillWidth: true }
                        Text { text: time; font.family: AsirTheme.fontFamily; font.pixelSize: 11; color: AsirTheme.textMuted }
                    }
                    Text { text: title; font.family: AsirTheme.fontFamily; font.pixelSize: 13; font.weight: Font.DemiBold; color: AsirTheme.textPrimary; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Text { text: body; font.family: AsirTheme.fontFamily; font.pixelSize: 12; color: AsirTheme.textSecondary; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                }
            }
        }
    }
}
