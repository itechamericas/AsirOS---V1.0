// AsirOS 1.0 — Overview (KWin QML effect "asiros-overview").
//
// Meta+W, the top-left hot corner or the top bar's Spaces button lay out every window of the
// current workspace as a live thumbnail on frosted glass over the wallpaper, with the
// workspaces in a strip and a search field that filters windows by title (Enter opens the first
// match). Click a window to switch to it; click empty space or press Escape to go back.
//
// Light by design: one blur of the wallpaper (skipped on the software renderer), plain
// rectangles and short opacity/scale animations. The ADE's own surfaces (wallpaper, top bar,
// dock) skip the switcher, so they are left out of the window list here as in Alt+Tab.
import QtQuick
import QtQuick.Effects
import QtQuick.Window
import QtQml.Models
import QtCore
import org.kde.kwin as KWinComponents
import org.kde.kirigami as Kirigami

KWinComponents.SceneEffect {
    id: effect

    // Theme: the ADE keeps its appearance in ~/.config/asiros/ade.conf.
    Settings {
        id: prefs
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/asiros/ade.conf"
        category: "Appearance"
        property bool darkMode: true
        property bool reducedMotion: false
    }
    readonly property bool dark: prefs.darkMode
    readonly property int motion: prefs.reducedMotion ? 0 : 1
    readonly property color glass: dark ? Qt.rgba(0.08, 0.11, 0.19, 0.50) : Qt.rgba(1, 1, 1, 0.50)
    readonly property color glassHover: dark ? Qt.rgba(0.14, 0.18, 0.28, 0.62) : Qt.rgba(1, 1, 1, 0.72)
    readonly property color glassBorder: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.70)
    readonly property color text: dark ? "#F8FAFC" : "#0F172A"
    readonly property color subtext: dark ? "#CBD5E1" : "#334155"
    readonly property color accent: dark ? "#60A5FA" : "#0369A1"

    function toggle() { effect.visible = !effect.visible; }

    KWinComponents.ShortcutHandler {
        name: "AsirOS Overview"
        text: "Toggle AsirOS Overview"
        sequence: "Meta+W"
        onActivated: effect.toggle()
    }
    KWinComponents.ScreenEdgeHandler {
        enabled: true
        edge: KWinComponents.ScreenEdgeHandler.TopLeftEdge
        onActivated: effect.toggle()
    }

    delegate: FocusScope {
        id: screen
        focus: true
        readonly property var output: KWinComponents.SceneView.screen
        readonly property bool softwareRenderer: GraphicsInfo.api === GraphicsInfo.Software
        property var wallpaper: null    // the ADE's wallpaper surface, for the backdrop
        property bool leaving: false

        function close() {
            if (leaving)
                return;
            leaving = true;
            hide.start();
        }
        function activate(w) {
            KWinComponents.Workspace.activeWindow = w;
            close();
        }

        Component.onCompleted: {
            content.opacity = 0;
            content.scale = 1.0 + 0.03 * effect.motion;
            show.start();
            search.forceActiveFocus();
        }
        ParallelAnimation {
            id: show
            NumberAnimation { target: content; property: "opacity"; to: 1; duration: 170 * effect.motion; easing.type: Easing.OutCubic }
            NumberAnimation { target: content; property: "scale"; to: 1; duration: 220 * effect.motion; easing.type: Easing.OutCubic }
            NumberAnimation { target: frost; property: "opacity"; from: 0; to: 1; duration: 170 * effect.motion }
        }
        ParallelAnimation {
            id: hide
            NumberAnimation { target: content; property: "opacity"; to: 0; duration: 130 * effect.motion; easing.type: Easing.InCubic }
            NumberAnimation { target: content; property: "scale"; to: 1.0 + 0.03 * effect.motion; duration: 130 * effect.motion; easing.type: Easing.InCubic }
            NumberAnimation { target: frost; property: "opacity"; to: 0; duration: 130 * effect.motion }
            onFinished: effect.visible = false
        }

        Keys.onEscapePressed: close()

        // ---- Backdrop: the live wallpaper, frosted ------------------------------------------
        KWinComponents.WindowFilterModel {
            id: everything
            activity: KWinComponents.Workspace.currentActivity
            screenName: screen.output.name
            windowModel: KWinComponents.WindowModel {}
        }
        Repeater {
            model: everything
            delegate: Item {
                // The ADE wallpaper is the shell's surface on KWin's desktop layer (0).
                Component.onCompleted: if (model.window.skipSwitcher && model.window.layer === 0) screen.wallpaper = model.window
                Component.onDestruction: if (screen.wallpaper === model.window) screen.wallpaper = null
            }
        }

        Rectangle { anchors.fill: parent; color: effect.dark ? "#0B1120" : "#DCE4EF" }
        Item {
            id: frost
            anchors.fill: parent
            KWinComponents.WindowThumbnail {
                id: wallpaperView
                anchors.fill: parent
                client: screen.wallpaper
                visible: screen.softwareRenderer && screen.wallpaper !== null
            }
            MultiEffect {
                anchors.fill: parent
                visible: !screen.softwareRenderer && screen.wallpaper !== null
                source: wallpaperView
                blurEnabled: true
                blur: 1.0
                blurMax: 40
                saturation: 0.2
                autoPaddingEnabled: false
            }
            Rectangle {
                anchors.fill: parent
                color: effect.dark ? Qt.rgba(0.02, 0.04, 0.10, screen.softwareRenderer ? 0.62 : 0.38)
                                   : Qt.rgba(0.96, 0.97, 0.99, screen.softwareRenderer ? 0.62 : 0.34)
            }
        }
        MouseArea { anchors.fill: parent; onClicked: screen.close() }

        Item {
            id: content
            anchors.fill: parent

            // ---- Search ---------------------------------------------------------------------
            Rectangle {
                id: searchBox
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: Math.round(parent.height * 0.045)
                width: Math.min(520, parent.width * 0.36)
                height: 44
                radius: 22
                color: effect.glass
                border.width: 1
                border.color: search.activeFocus ? effect.accent : effect.glassBorder
                Kirigami.Icon {
                    id: searchIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18; height: 18
                    source: "search-symbolic"
                    color: effect.subtext
                    isMask: true
                }
                TextInput {
                    id: search
                    anchors.fill: parent
                    anchors.leftMargin: 44
                    anchors.rightMargin: 20
                    verticalAlignment: TextInput.AlignVCenter
                    color: effect.text
                    selectionColor: effect.accent
                    font.pixelSize: 16
                    selectByMouse: true
                    clip: true
                    Keys.onEscapePressed: text !== "" ? (text = "") : screen.close()
                    // Enter opens the first match.
                    onAccepted: {
                        const first = grid.count > 0 ? grid.itemAtIndex(0) : null;
                        if (first)
                            screen.activate(first.win);
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "Search windows"
                        color: effect.subtext
                        font.pixelSize: 16
                    }
                }
            }

            // ---- Workspaces -----------------------------------------------------------------
            Row {
                id: spaces
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: searchBox.bottom
                anchors.topMargin: 20
                spacing: 14
                Repeater {
                    model: KWinComponents.VirtualDesktopModel {}
                    delegate: Column {
                        id: space
                        required property var desktop
                        readonly property bool current: KWinComponents.Workspace.currentDesktop === desktop
                        spacing: 6
                        Rectangle {
                            width: Math.round(Math.min(150, screen.width * 0.08))
                            height: Math.round(width * screen.height / Math.max(1, screen.width))
                            radius: 10
                            color: effect.glass
                            border.width: space.current ? 2 : 1
                            border.color: space.current ? effect.accent : (spaceArea.containsMouse ? effect.subtext : effect.glassBorder)
                            clip: true
                            KWinComponents.WindowThumbnail {
                                anchors.fill: parent
                                anchors.margins: 2
                                client: screen.wallpaper
                                opacity: 0.85
                            }
                            MouseArea {
                                id: spaceArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: KWinComponents.Workspace.currentDesktop = space.desktop
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: space.desktop.name
                            color: space.current ? effect.text : effect.subtext
                            font.pixelSize: 12
                            font.weight: space.current ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }

            // ---- Windows of this workspace --------------------------------------------------
            KWinComponents.WindowFilterModel {
                id: windows
                activity: KWinComponents.Workspace.currentActivity
                desktop: KWinComponents.Workspace.currentDesktop
                screenName: screen.output.name
                windowModel: KWinComponents.WindowModel {}
                minimizedWindows: true
                filter: search.text
                windowType: ~KWinComponents.WindowFilterModel.Dock
                            & ~KWinComponents.WindowFilterModel.Desktop
                            & ~KWinComponents.WindowFilterModel.Notification
                            & ~KWinComponents.WindowFilterModel.CriticalNotification
            }
            DelegateModel {
                id: shown
                model: windows
                groups: DelegateModelGroup { id: listed; name: "listed"; includeByDefault: false }
                filterOnGroup: "listed"
                items.onChanged: refilter()
                function refilter() {
                    for (let i = 0; i < items.count; ++i) {
                        const entry = items.get(i);
                        entry.inListed = !entry.model.window.skipSwitcher;
                    }
                }
                delegate: windowCard
            }

            GridView {
                id: grid
                readonly property real areaTop: spaces.y + spaces.height + 36
                readonly property real areaW: content.width * 0.86
                readonly property real areaH: content.height - areaTop - content.height * 0.06
                readonly property int n: Math.max(1, count)
                // Pick the column count that gives the largest cards for this screen shape.
                readonly property int columns: {
                    let best = 1, bestSize = 0;
                    for (let c = 1; c <= n; ++c) {
                        const rows = Math.ceil(n / c);
                        const size = Math.min(areaW / c, (areaH / rows) / 0.7);
                        if (size > bestSize) { bestSize = size; best = c; }
                    }
                    return best;
                }
                readonly property int rows: Math.ceil(n / columns)
                x: (content.width - width) / 2
                y: areaTop + Math.max(0, (areaH - height) / 2)
                width: cellWidth * Math.min(columns, n)
                height: cellHeight * rows
                interactive: false
                cellWidth: Math.min(areaW / columns, (areaH / rows) / 0.7, 620)
                cellHeight: cellWidth * 0.7
                model: shown
            }

            Component {
                id: windowCard
                Item {
                    id: card
                    readonly property var win: model.window
                    width: grid.cellWidth
                    height: grid.cellHeight

                    Item {
                        id: frame
                        anchors.fill: parent
                        anchors.margins: Math.max(10, grid.cellWidth * 0.04)
                        scale: hover.containsMouse ? 1.025 : 1.0
                        Behavior on scale { NumberAnimation { duration: 120 * effect.motion; easing.type: Easing.OutCubic } }

                        Rectangle {
                            id: shot
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: label.top
                            anchors.bottomMargin: 8
                            radius: 14
                            color: hover.containsMouse ? effect.glassHover : effect.glass
                            border.width: hover.containsMouse ? 2 : 1
                            border.color: hover.containsMouse ? effect.accent : effect.glassBorder
                            KWinComponents.WindowThumbnail {
                                anchors.fill: parent
                                anchors.margins: 10
                                client: card.win
                                opacity: card.win.minimized ? 0.55 : 1.0
                            }
                        }
                        Row {
                            id: label
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            spacing: 8
                            Kirigami.Icon {
                                width: 20; height: 20
                                anchors.verticalCenter: parent.verticalCenter
                                source: card.win.icon
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, frame.width - 36)
                                elide: Text.ElideRight
                                text: card.win.caption
                                color: effect.text
                                font.pixelSize: 13
                                font.weight: Font.Medium
                            }
                        }
                        MouseArea {
                            id: hover
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            onClicked: (mouse) => mouse.button === Qt.MiddleButton ? card.win.closeWindow() : screen.activate(card.win)
                        }
                        // Close: the same red light as on the title bar.
                        Rectangle {
                            anchors.horizontalCenter: shot.left
                            anchors.verticalCenter: shot.top
                            anchors.horizontalCenterOffset: 6
                            anchors.verticalCenterOffset: 6
                            width: 24; height: 24; radius: 12
                            visible: card.win.closeable && (hover.containsMouse || closeArea.containsMouse)
                            color: closeArea.pressed ? Qt.darker("#FF5F57", 1.2) : "#FF5F57"
                            border.width: 1
                            border.color: Qt.rgba(0, 0, 0, 0.18)
                            Text { anchors.centerIn: parent; text: "×"; color: "#4D0000"; font.pixelSize: 17; font.weight: Font.Bold }
                            MouseArea {
                                id: closeArea
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                onClicked: card.win.closeWindow()
                            }
                        }
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: grid.areaTop + grid.areaH / 2 - height / 2
                visible: grid.count === 0
                text: search.text === "" ? "No open windows on this workspace" : "No windows match “" + search.text + "”"
                color: effect.subtext
                font.pixelSize: 16
            }
        }
    }
}
