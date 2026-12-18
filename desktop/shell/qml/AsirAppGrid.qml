// AsirOS 1.0 — ADE "All Applications" grid.
// Lists the installed applications (.desktop entries from the system, Flatpak, Snap and the
// user's own data directory), follows installs and removals live, and starts an application by
// opening "asiros-launch:<desktop-id>" (handled by /usr/libexec/asiros-launch).
// Reading .desktop files needs QML_XHR_ALLOW_FILE_READ=1, which asiros-shell sets.
import QtQuick
import QtQuick.Controls
import QtCore
import Qt.labs.folderlistmodel
import org.kde.kirigami as Kirigami
import AsirDesign 1.0

Item {
    id: root

    property string query: ""
    property string category: ""        // launcher category, "" for all
    signal launched(string appId)

    function launch(appId) {
        if (appId === "asiros-about.desktop") {
            root.launched(appId);
            return;
        }
        Qt.openUrlExternally("asiros-launch:" + appId);
        root.launched(appId);
    }
    function launchFirst() {
        if (apps.count > 0)
            launch(apps.get(0).appId);
    }

    // allApps holds every installed application; apps is what the grid shows.
    property var allApps: []
    ListModel { id: apps }
    onQueryChanged: applyFilter()
    onCategoryChanged: applyFilter()

    // Launcher categories and the freedesktop categories they collect (menu specification).
    readonly property var categoryMap: ({
        "Internet": ["Network", "WebBrowser", "Email", "Chat", "InstantMessaging"],
        "Office": ["Office", "WordProcessor", "Spreadsheet", "Presentation", "Calendar"],
        "Graphics": ["Graphics", "Photography", "Viewer", "2DGraphics", "3DGraphics"],
        "Multimedia": ["AudioVideo", "Audio", "Video", "Player", "Music"],
        "Development": ["Development", "IDE", "TextEditor"],
        "System": ["System", "Settings", "PackageManager", "Monitor", "TerminalEmulator", "FileManager"],
        "Utilities": ["Utility", "Archiving", "Accessories", "Calculator"]
    })

    function inCategory(app) {
        if (root.category === "")
            return true;
        var wanted = categoryMap[root.category] || [root.category];
        for (var i = 0; i < wanted.length; ++i)
            if (app.categories.indexOf(";" + wanted[i] + ";") !== -1)
                return true;
        return false;
    }

    function applyFilter() {
        var q = root.query;
        apps.clear();
        allApps.forEach(function (a) {
            var hit = q === "" ? root.inCategory(a)
                    : (a.name.toLowerCase().indexOf(q) !== -1 || a.comment.toLowerCase().indexOf(q) !== -1
                       || a.appId.toLowerCase().indexOf(q) !== -1 || a.keywords.indexOf(q) !== -1);
            if (hit)
                apps.append(a);
        });
    }

    // Application directories, in XDG lookup order (the first entry for an id wins).
    readonly property string dataHome: StandardPaths.writableLocation(StandardPaths.GenericDataLocation).toString()
    readonly property var appDirs: [
        dataHome + "/applications",
        dataHome + "/flatpak/exports/share/applications",
        "file:///usr/local/share/applications",
        "file:///usr/share/applications",
        "file:///var/lib/flatpak/exports/share/applications",
        "file:///var/lib/snapd/desktop/applications"
    ]

    // One FolderListModel per directory: it watches its folder, so applications installed from
    // the App Store, or with apt or flatpak in a terminal, appear without restarting the shell.
    Instantiator {
        id: dirModels
        model: root.appDirs
        delegate: FolderListModel {
            required property var modelData
            folder: modelData
            nameFilters: ["*.desktop"]
            showDirs: false
            showHidden: false
            onCountChanged: rescanTimer.restart()
            onStatusChanged: rescanTimer.restart()
        }
    }

    // A directory that does not exist yet cannot be watched: /var/lib/snapd/desktop/applications
    // appears with the first snap, a Flatpak export directory with the first Flatpak. Re-point
    // empty models at their folders now and then so a directory created later is picked up.
    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            for (var d = 0; d < dirModels.count; ++d) {
                var m = dirModels.objectAt(d);
                if (m && m.count === 0) {
                    var f = m.folder;
                    m.folder = "";
                    m.folder = f;
                }
            }
        }
    }

    Timer {
        id: rescanTimer
        interval: 400
        onTriggered: root.rescan()
    }

    property int generation: 0

    function rescan() {
        generation += 1;
        var gen = generation;
        var seen = {};
        var pending = [];
        for (var d = 0; d < dirModels.count; ++d) {
            var m = dirModels.objectAt(d);
            if (!m || m.status !== FolderListModel.Ready)
                continue;
            for (var i = 0; i < m.count; ++i) {
                var name = m.get(i, "fileName");
                var appId = name.replace(/\.desktop$/, "");
                if (seen[appId] || appId === "asiros-launch" || appId === "asiros-system")
                    continue;
                seen[appId] = true;
                pending.push({ id: appId, path: m.get(i, "filePath") });
            }
        }
        var results = [];
        var remaining = pending.length;
        if (remaining === 0) {
            allApps = [];
            applyFilter();
            return;
        }
        pending.forEach(function (entry) {
            var xhr = new XMLHttpRequest();
            xhr.onreadystatechange = function () {
                if (xhr.readyState !== XMLHttpRequest.DONE)
                    return;
                var app = root.parseDesktopEntry(xhr.responseText, entry.id);
                if (app)
                    results.push(app);
                remaining -= 1;
                if (remaining === 0 && gen === root.generation) {
                    results.sort(function (a, b) { return a.name.localeCompare(b.name); });
                    root.allApps = results;
                    root.applyFilter();
                }
            };
            xhr.open("GET", "file://" + entry.path);
            xhr.send();
        });
    }

    function parseDesktopEntry(text, appId) {
        if (!text)
            return null;
        var inMain = false;
        var keys = {};
        var lines = text.split("\n");
        for (var i = 0; i < lines.length; ++i) {
            var line = lines[i].trim();
            if (line.length === 0 || line[0] === "#")
                continue;
            if (line[0] === "[") {
                inMain = (line === "[Desktop Entry]");
                continue;
            }
            if (!inMain)
                continue;
            var eq = line.indexOf("=");
            if (eq <= 0)
                continue;
            var key = line.substring(0, eq).trim();
            if (!(key in keys))
                keys[key] = line.substring(eq + 1).trim();
        }
        if (keys["Type"] !== "Application" || !keys["Name"])
            return null;
        if (keys["NoDisplay"] === "true" || keys["Hidden"] === "true")
            return null;
        var desktop = "ADE";
        if (keys["OnlyShowIn"] && keys["OnlyShowIn"].split(";").indexOf(desktop) === -1)
            return null;
        if (keys["NotShowIn"] && keys["NotShowIn"].split(";").indexOf(desktop) !== -1)
            return null;
        return {
            appId: appId,
            name: keys["Name"],
            comment: keys["GenericName"] || keys["Comment"] || "",
            icon: keys["Icon"] || "",
            categories: ";" + (keys["Categories"] || "").replace(/;?$/, ";"),
            keywords: (keys["Keywords"] || "").toLowerCase()
        };
    }

    Component.onCompleted: rescanTimer.restart()
    // Also re-read when the launcher is opened: a safety net for installs the folder watch can
    // miss (a directory replaced wholesale, an export directory created after start-up).
    function refresh() { rescanTimer.restart(); }

    GridView {
        id: grid
        anchors.fill: parent
        clip: true
        cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 116)))
        cellHeight: 104
        model: apps
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        delegate: Item {
            id: tile
            required property int index
            required property string appId
            required property string name
            required property string comment
            required property string icon
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: 14
                // With a search, the first result is what Enter starts.
                readonly property bool firstHit: tile.index === 0 && root.query !== ""
                color: tileMouse.containsMouse || firstHit ? AsirTheme.glassFillSubtle : "transparent"
                border.width: tileMouse.containsMouse || firstHit ? 1 : 0
                border.color: firstHit ? AsirTheme.accent : AsirTheme.glassBorderSubtle

                Kirigami.Icon {
                    id: appIcon
                    width: 48; height: 48
                    anchors.top: parent.top
                    anchors.topMargin: 10
                    anchors.horizontalCenter: parent.horizontalCenter
                    // Icon names resolve through the icon theme (Breeze, hicolor, Flatpak exports);
                    // snaps and some other apps give an absolute path.
                    source: tile.icon.length > 0 && tile.icon[0] === "/" ? "file://" + tile.icon : tile.icon
                    fallback: "application-x-executable"
                    scale: tileMouse.pressed ? 0.92 : 1.0
                    Behavior on scale { NumberAnimation { duration: AsirTheme.durationFast } }
                }

                Text {
                    anchors.top: appIcon.bottom
                    anchors.topMargin: 8
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.name
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 12
                    color: AsirTheme.textPrimary
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.launch(tile.appId)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: apps.count === 0
            text: root.allApps.length === 0 ? "Loading applications..." : "No matching applications"
            font.family: AsirTheme.fontFamily
            font.pixelSize: 13
            color: AsirTheme.textMuted
        }
    }
}
