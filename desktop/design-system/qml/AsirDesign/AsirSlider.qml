import QtQuick
import QtQuick.Controls

Slider {
    id: slider
    implicitWidth: 180
    implicitHeight: AsirTheme.easyMode ? 32 : 26
    focusPolicy: Qt.StrongFocus

    background: Rectangle {
        x: slider.leftPadding
        y: slider.topPadding + slider.availableHeight / 2 - height / 2
        width: slider.availableWidth
        height: AsirTheme.easyMode ? 6 : 4
        radius: height / 2
        color: AsirTheme.borderSubtle

        Rectangle {
            width: slider.visualPosition * parent.width
            height: parent.height
            radius: height / 2
            color: AsirTheme.accent
        }
    }

    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: slider.topPadding + slider.availableHeight / 2 - height / 2
        width: AsirTheme.easyMode ? 20 : 16
        height: width
        radius: width / 2
        color: AsirTheme.surfaceElevated
        border.width: 2
        border.color: slider.pressed ? AsirTheme.accentHover : AsirTheme.accent
    }
}
