// AsirOS 1.0 — Asir Adaptive Taskbar: adjustable edge (bottom/top/left/right),
// adaptive density, Easy Mode labels, pinned + running apps, and live window previews.
import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.layershell 1.0 as LayerShell
import org.kde.kirigami as Kirigami
import org.kde.taskmanager 0.1 as TaskManager
import AsirDesign 1.0
import AsirOS 1.0

Window {
    id: dock
    required property var shell

    readonly property bool vertical: AsirTheme.taskbarPosition === "left" || AsirTheme.taskbarPosition === "right"

    // Pinned desktop entries (filtered against actually installed applications — never fake).
    // Konsole is not pinned: the dock already has the built-in Terminal next to Start, and two
    // identical terminal icons side by side look like a mistake. Konsole stays in the launcher.
    readonly property var wanted: [
        "asiros-install.desktop",
        "org.kde.dolphin.desktop",
        "org.gnome.Epiphany.desktop",
        "org.kde.discover.desktop",
        "org.kde.kate.desktop",
        "org.kde.plasma-systemmonitor.desktop"
    ]
    property bool edgeHot: false
    readonly property bool tucked: AsirTheme.edgeDock && !edgeHot
    property var pinned: []
    function refreshPinned() {
        var found = {};
        var left = wanted.length;
        wanted.forEach(function (id) {
            var xhr = new XMLHttpRequest();
            xhr.onreadystatechange = function () {
                if (xhr.readyState !== XMLHttpRequest.DONE)
                    return;
                found[id] = xhr.responseText.length > 0;
                if (--left === 0)
                    dock.pinned = dock.wanted.filter(function (w) { return found[w]; })
                                             .map(function (w) { return "applications:" + w; });
            };
            xhr.open("GET", "file:///usr/share/applications/" + id);
            xhr.send();
        });
    }
    Component.onCompleted: refreshPinned()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: dock.refreshPinned() }

    transientParent: null
    LayerShell.Window.scope: "asiros-dock"
    LayerShell.Window.layer: LayerShell.Window.LayerTop
    LayerShell.Window.anchors: {
        if (AsirTheme.taskbarPosition === "left") return LayerShell.Window.AnchorLeft;
        if (AsirTheme.taskbarPosition === "right") return LayerShell.Window.AnchorRight;
        if (AsirTheme.taskbarPosition === "top") return LayerShell.Window.AnchorTop;
        return LayerShell.Window.AnchorBottom;
    }
    LayerShell.Window.exclusionZone: dock.tucked ? 0 : shell.dockReserve
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone

    visible: true
    width: vertical
           ? (dock.tucked ? 8 : shell.dockReserve)
           : Math.min(shell.width - 28, layoutBox.implicitWidth + 32)
    height: vertical
            ? Math.min(shell.height - shell.topBarHeight - 28, layoutBox.implicitHeight + 32)
            : (dock.tucked ? 8 : shell.dockReserve)
    HoverHandler { onHoveredChanged: dock.edgeHot = hovered }
    color: "transparent"
    title: "Asir Adaptive Taskbar"

    function updateBlur() {
        WindowEffects.setBlur(dock, Qt.rect(plate.x, plate.y, plate.width, plate.height), plate.radius,
                              AsirTheme.blurEnabled);
    }
    onWidthChanged: updateBlur()
    onHeightChanged: updateBlur()
    onVisibleChanged: if (visible) updateBlur()
    Connections { target: AsirTheme; function onBlurEnabledChanged() { dock.updateBlur(); } }

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        sortMode: TaskManager.TasksModel.SortManual
        launchInPlace: true
        separateLaunchers: false
        filterByVirtualDesktop: false
        filterByScreen: false
        launcherList: dock.pinned
    }

    AsirGlass {
        id: plate
        anchors.centerIn: parent
        width: dock.vertical ? AsirTheme.dockSize : (AsirTheme.dockFloating ? (parent.width - 16) : parent.width)
        height: dock.vertical ? (AsirTheme.dockFloating ? (parent.height - 16) : parent.height) : AsirTheme.dockSize
        radius: AsirTheme.dockFloating ? 18 : 0
        elevated: false

        GridLayout {
            id: layoutBox
            anchors.centerIn: parent
            flow: dock.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            columns: dock.vertical ? 1 : 64
            rows: dock.vertical ? 64 : 1
            columnSpacing: AsirTheme.easyMode ? 8 : 5
            rowSpacing: AsirTheme.easyMode ? 8 : 5

            AsirDockItem {
                label: "Start"
                iconName: "view-app-grid-symbolic"
                symbolic: true
                active: dock.shell.launcherOpen
                onActivated: dock.shell.togglePopup("launcher")
            }

            Rectangle {
                Layout.preferredWidth: dock.vertical ? 28 : 1
                Layout.preferredHeight: dock.vertical ? 1 : 28
                Layout.alignment: Qt.AlignCenter
                color: AsirTheme.glassBorder
            }

            // Built-in native login shell terminal
            AsirDockItem {
                label: "Terminal"
                iconName: "utilities-terminal"
                running: dock.shell.terminalOpen
                active: dock.shell.terminalOpen
                onActivated: dock.shell.toggleTerminal()
            }

            Repeater {
                model: tasks
                delegate: AsirDockItem {
                    id: task
                    required property int index
                    required property var model
                    visible: !/^(org\.asiros\.shell|asiros-shell(-bin)?)(\.desktop)?$/.test(String(model.AppId || ""))
                    label: model.display || ""
                    iconSource: model.decoration
                    running: model.IsWindow === true
                    active: model.IsActive === true
                    minimized: model.IsMinimized === true
                    attention: model.IsDemandingAttention === true
                    canClose: model.IsWindow === true

                    function startApp() {
                        var id = String(model.LauncherUrlWithoutIcon || "").replace(/^applications:/, "")
                                 || model.AppId;
                        if (id)
                            dock.shell.launchApp(id);
                    }
                    onActivated: {
                        var idx = tasks.makeModelIndex(index);
                        dock.shell.closePopups();
                        if (model.IsLauncher || model.IsStartup)
                            startApp();
                        else if (model.IsActive)
                            tasks.requestToggleMinimized(idx);
                        else
                            tasks.requestActivate(idx);
                    }
                    onNewInstance: startApp()
                    onMinimizeRequested: tasks.requestToggleMinimized(tasks.makeModelIndex(index))
                    onSnapLeftRequested: {
                        tasks.requestActivate(tasks.makeModelIndex(index));
                        dock.shell.ubuntu.tileWindow("left");
                    }
                    onSnapRightRequested: {
                        tasks.requestActivate(tasks.makeModelIndex(index));
                        dock.shell.ubuntu.tileWindow("right");
                    }
                    onCloseRequested: tasks.requestClose(tasks.makeModelIndex(index))
                }
            }

            Rectangle {
                Layout.preferredWidth: dock.vertical ? 28 : 1
                Layout.preferredHeight: dock.vertical ? 1 : 28
                Layout.alignment: Qt.AlignCenter
                color: AsirTheme.glassBorder
            }

            AsirDockItem {
                label: "Settings"
                iconName: "preferences-system"
                running: dock.shell.settingsOpen
                active: dock.shell.settingsOpen
                onActivated: dock.shell.settingsOpen ? (dock.shell.settingsOpen = false) : dock.shell.openSettings("appearance")
            }
        }
    }
}
