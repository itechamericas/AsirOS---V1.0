// AsirOS 1.0 — ADE calendar pop-up: time, date and a month view.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AsirDesign 1.0

AsirGlass {
    id: cal
    required property var shell
    radius: 20
    strong: true
    height: col.implicitHeight + 36

    property int month: shell.now.getMonth()
    property int year: shell.now.getFullYear()
    onVisibleChanged: if (visible) { month = shell.now.getMonth(); year = shell.now.getFullYear(); }

    function step(delta) {
        var d = new Date(year, month + delta, 1);
        month = d.getMonth();
        year = d.getFullYear();
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 18
        spacing: 10

        Text {
            text: Qt.formatTime(cal.shell.now, "HH:mm")
            font.family: AsirTheme.fontFamily
            font.pixelSize: 40
            font.weight: Font.Light
            font.features: { "tnum": 1 }
            color: AsirTheme.textPrimary
        }
        Text {
            text: Qt.formatDate(cal.shell.now, "dddd, d MMMM yyyy")
            font.family: AsirTheme.fontFamily
            font.pixelSize: 13
            font.weight: Font.Medium
            color: AsirTheme.accent
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AsirTheme.glassBorderSubtle }

        RowLayout {
            Layout.fillWidth: true
            AsirBarButton { iconName: "go-previous-symbolic"; tip: "Previous month"; onClicked: cal.step(-1) }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDate(new Date(cal.year, cal.month, 1), "MMMM yyyy")
                font.family: AsirTheme.fontFamily
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: AsirTheme.textPrimary
            }
            AsirBarButton { iconName: "go-next-symbolic"; tip: "Next month"; onClicked: cal.step(1) }
        }

        DayOfWeekRow {
            Layout.fillWidth: true
            locale: grid.locale
            delegate: Text {
                required property string shortName
                text: shortName
                horizontalAlignment: Text.AlignHCenter
                font.family: AsirTheme.fontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: AsirTheme.textMuted
            }
        }

        MonthGrid {
            id: grid
            Layout.fillWidth: true
            // A MonthGrid always shows six weeks; inside a layout its implicit height can
            // come out as zero, so give it one.
            Layout.preferredHeight: 6 * 34
            month: cal.month
            year: cal.year
            locale: Qt.locale()
            delegate: Item {
                required property var model
                implicitHeight: 34
                implicitWidth: 34
                readonly property bool today: model.today
                Rectangle {
                    anchors.centerIn: parent
                    width: 30; height: 30
                    radius: 15
                    color: parent.today ? AsirTheme.accent : "transparent"
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.model.day
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 12
                    font.weight: parent.today ? Font.Bold : Font.Normal
                    color: parent.today ? AsirTheme.textOnAccent
                         : parent.model.month === cal.month ? AsirTheme.textPrimary : AsirTheme.textMuted
                }
            }
        }
    }
}
