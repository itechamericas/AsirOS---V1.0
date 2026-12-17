import QtQuick
import QtQuick.Effects

Item {
    id: glass

    property real radius: AsirTheme.radiusLg
    property bool strong: false
    property bool subtle: false
    property bool elevated: true
    property var backdropSource: null
    property Item backdropRoot: null
    property color tintColor: strong ? AsirTheme.glassFillStrong
                             : subtle ? AsirTheme.glassFillSubtle
                             : AsirTheme.glassFill
    property color borderColor: AsirTheme.glassBorder

    default property alias contentData: contentHost.data

    // Soft ambient elevation shadow
    Rectangle {
        visible: glass.elevated
        anchors.fill: parent
        anchors.topMargin: 6
        anchors.bottomMargin: -6
        anchors.leftMargin: 2
        anchors.rightMargin: 2
        radius: glass.radius + 2
        color: AsirTheme.glassShadow
        opacity: 0.55
    }

    // Clipped glass body
    Rectangle {
        id: glassBody
        anchors.fill: parent
        radius: glass.radius
        color: "transparent"
        clip: true

        // Live frosted-glass backdrop blur from wallpaper source
        Item {
            id: blurContainer
            anchors.fill: parent
            visible: AsirTheme.blurEnabled && glass.backdropSource !== null && glass.backdropRoot !== null

            ShaderEffectSource {
                id: backdropCrop
                anchors.fill: parent
                sourceItem: glass.backdropSource
                live: true
                hideSource: false
                sourceRect: {
                    if (!glass.backdropRoot) return Qt.rect(0, 0, glass.width, glass.height);
                    var pt = glass.mapToItem(glass.backdropRoot, 0, 0);
                    return Qt.rect(pt.x, pt.y, glass.width, glass.height);
                }
                visible: false
            }

            MultiEffect {
                anchors.fill: parent
                source: backdropCrop
                blurEnabled: true
                blur: 0.78
                blurMax: 32
                saturation: AsirTheme.darkMode ? 0.28 : 0.18
                brightness: AsirTheme.darkMode ? -0.04 : 0.08
            }
        }

        // Translucent frosted glass tint
        Rectangle {
            anchors.fill: parent
            radius: glass.radius
            color: glass.tintColor
            Behavior on color {
                ColorAnimation { duration: AsirTheme.durationNormal; easing.type: Easing.OutCubic }
            }
        }

        // Subtle inner top specular reflection (beveled glass sheen)
        Rectangle {
            anchors.fill: parent
            radius: glass.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: AsirTheme.glassHighlightTop }
                GradientStop { position: 0.18; color: AsirTheme.glassHighlightBottom }
                GradientStop { position: 1.0; color: "transparent" }
            }
            opacity: AsirTheme.darkMode ? 0.45 : 0.65
        }

        // Crisp luminous glass border
        Rectangle {
            anchors.fill: parent
            radius: glass.radius
            color: "transparent"
            border.width: 1
            border.color: glass.borderColor
        }
    }

    Item {
        id: contentHost
        anchors.fill: parent
    }
}
