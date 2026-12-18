// AsirOS 1.0 — ADE dock: pinned applications and every open window.
// A layer-shell surface on the bottom edge. Its task list is KDE's TasksModel (libtaskmanager),
// fed by KWin through org_kde_plasma_window_management, which KWin grants to asiros-shell-bin
// (X-KDE-Wayland-Interfaces in org.asiros.shell.desktop).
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

    // Applications pinned to the dock (desktop entry ids). Running windows of other
    // applications are added after them while they are open.
    readonly property var wanted: [
        "asiros-install.desktop",
        "org.kde.konsole.desktop",
        "org.kde.dolphin.desktop",
        "org.gnome.Epiphany.desktop",
        "org.kde.discover.desktop",
        "org.kde.kate.desktop",
        "org.kde.plasma-systemmonitor.desktop"
    ]
    property bool edgeHot: false
    readonly property bool tucked: AsirTheme.edgeDock && !edgeHot
    // Only pinned applications that are installed (removing one from the App Store drops it).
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
    LayerShell.Window.anchors: LayerShell.Window.AnchorBottom
    LayerShell.Window.exclusionZone: dock.tucked ? 0 : shell.dockReserve
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone

    visible: true
    width: Math.min(shell.width - 32, row.implicitWidth + 2 * 14 + 2 * 10)
    height: dock.tucked ? 8 : shell.dockReserve
    HoverHandler { onHoveredChanged: dock.edgeHot = hovered }
    color: "transparent"
    title: "AsirOS Dock"

    function updateBlur() {
        WindowEffects.setBlur(dock, Qt.rect(plate.x, plate.y, plate.width, plate.height), plate.radius,
                              AsirTheme.blurEnabled);
    }
    onWidthChanged: updateBlur()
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
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: AsirTheme.dockFloating ? 10 : 0
        width: AsirTheme.dockFloating ? (parent.width - 20) : parent.width
        height: AsirTheme.dockSize
        radius: AsirTheme.dockFloating ? 20 : 0
        elevated: false

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6

            AsirDockItem {
                label: "Applications"
                iconName: "view-app-grid-symbolic"
                symbolic: true
                active: dock.shell.launcherOpen
                onActivated: dock.shell.togglePopup("launcher")
            }

            Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 30; color: AsirTheme.glassBorder }

            // The built-in terminal: the user's Ubuntu login shell (TerminalSession).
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
                    // The shell's own windows (terminal, settings) have their own dock items.
                    visible: !/^(org\.asiros\.shell|asiros-shell(-bin)?)(\.desktop)?$/.test(String(model.AppId || ""))
                    label: model.display || ""
                    iconSource: model.decoration
                    running: model.IsWindow === true
                    active: model.IsActive === true
                    attention: model.IsDemandingAttention === true
                    // Starting an application goes through asiros-launch, like the launcher grid;
                    // windows are activated and minimized through KWin (TasksModel).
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
                    onCloseRequested: tasks.requestClose(tasks.makeModelIndex(index))
                    canClose: model.IsWindow === true
                }
            }

            Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 30; color: AsirTheme.glassBorder }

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
