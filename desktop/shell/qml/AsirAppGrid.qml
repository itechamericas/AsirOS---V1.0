// AsirOS 1.0 — ADE "All Applications" grid (Phase 4)
// Lists the installed applications (.desktop entries from the system, Flatpak and the user's
// own data directory), follows installs and removals live, and starts an application by
// opening "asiros-launch:<desktop-id>" (handled by /usr/libexec/asiros-launch).
// Reading .desktop files needs QML_XHR_ALLOW_FILE_READ=1, which asiros-shell sets.
import QtQuick
import QtQuick.Controls
import Qt.labs.folderlistmodel
import AsirDesign 1.0

Item {
    id: root

    property string query: ""
    signal launched(string appId)

    function launch(appId) {
        Qt.openUrlExternally("asiros-launch:" + appId);
        root.launched(appId);
    }

    // allApps holds every installed application; apps is what the grid shows for the query.
    property var allApps: []
    ListModel { id: apps }
    onQueryChanged: applyFilter()

    function applyFilter() {
        var q = root.query;
        apps.clear();
        allApps.forEach(function (a) {
            if (q === "" || a.name.toLowerCase().indexOf(q) !== -1 ||
                    a.comment.toLowerCase().indexOf(q) !== -1 || a.appId.toLowerCase().indexOf(q) !== -1)
                apps.append(a);
        });
    }

    // One FolderListModel per applications directory; FolderListModel watches its folder,
    // so applications installed from the app store appear without restarting the shell.
    property var appDirs: [
        "file:///usr/share/applications",
        "file:///usr/local/share/applications",
        "file:///var/lib/flatpak/exports/share/applications",
        "file:///var/lib/snapd/desktop/applications"
    ]

    Instantiator {
        id: dirModels
        model: root.appDirs
        delegate: FolderListModel {
            folder: modelData
            nameFilters: ["*.desktop"]
            showDirs: false
            showHidden: false
            onCountChanged: rescanTimer.restart()
            onStatusChanged: rescanTimer.restart()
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
                // The first directory wins, as in the XDG lookup order.
                if (seen[appId] || appId === "asiros-launch")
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
            icon: keys["Icon"] || ""
        };
    }

    function iconCandidates(icon) {
        if (!icon)
            return [];
        if (icon[0] === "/")
            return ["file://" + icon];
        var c = [];
        var themes = ["/usr/share/icons/breeze/apps/48/", "/usr/share/icons/hicolor/scalable/apps/",
                      "/var/lib/flatpak/exports/share/icons/hicolor/scalable/apps/"];
        themes.forEach(function (t) { c.push("file://" + t + icon + ".svg"); });
        ["128x128", "64x64", "48x48"].forEach(function (s) {
            c.push("file:///usr/share/icons/hicolor/" + s + "/apps/" + icon + ".png");
            c.push("file:///var/lib/flatpak/exports/share/icons/hicolor/" + s + "/apps/" + icon + ".png");
        });
        c.push("file:///usr/share/pixmaps/" + icon + ".png");
        c.push("file:///usr/share/pixmaps/" + icon + ".svg");
        return c;
    }

    Component.onCompleted: rescanTimer.restart()

    GridView {
        id: grid
        anchors.fill: parent
        clip: true
        cellWidth: Math.floor(width / 4)
        cellHeight: 86
        model: apps
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        delegate: Item {
            id: tile
            required property string appId
            required property string name
            required property string comment
            required property string icon
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: 12
                color: tileMouse.containsMouse ? AsirTheme.glassFillSubtle : "transparent"
                border.width: tileMouse.containsMouse ? 1 : 0
                border.color: AsirTheme.glassBorderSubtle

                Item {
                    id: iconBox
                    width: 36; height: 36
                    anchors.top: parent.top
                    anchors.topMargin: 8
                    anchors.horizontalCenter: parent.horizontalCenter

                    property var candidates: root.iconCandidates(tile.icon)
                    property int index: 0

                    Image {
                        id: iconImage
                        anchors.fill: parent
                        sourceSize: Qt.size(72, 72)
                        asynchronous: true
                        fillMode: Image.PreserveAspectFit
                        source: iconBox.index < iconBox.candidates.length ? iconBox.candidates[iconBox.index] : ""
                        onStatusChanged: {
                            if (status === Image.Error && iconBox.index < iconBox.candidates.length)
                                iconBox.index += 1;
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        visible: iconImage.status !== Image.Ready
                        color: AsirTheme.accent
                        Text {
                            anchors.centerIn: parent
                            text: tile.name.length > 0 ? tile.name[0].toUpperCase() : "?"
                            font.family: AsirTheme.fontFamily
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            color: "#FFFFFF"
                        }
                    }
                }

                Text {
                    anchors.top: iconBox.bottom
                    anchors.topMargin: 6
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.name
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    font.family: AsirTheme.fontFamily
                    font.pixelSize: 11
                    color: AsirTheme.textPrimary
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.launch(tile.appId)
                }

                ToolTip.visible: tileMouse.containsMouse && tile.comment.length > 0
                ToolTip.delay: 600
                ToolTip.text: tile.comment
            }
        }

        Text {
            anchors.centerIn: parent
            visible: apps.count === 0
            text: root.allApps.length === 0 ? "Loading applications..." : "No matching applications"
            font.family: AsirTheme.fontFamily
            font.pixelSize: 12
            color: AsirTheme.textMuted
        }
    }
}
