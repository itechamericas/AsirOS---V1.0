import QtQuick

// AsirOS 1.0 — the Dawn shell's view of the real Ubuntu system.
//
// /usr/libexec/asiros-system (started by asiros-shell) writes the state of the system, taken
// from Ubuntu's own tools (wpctl, nmcli, systemctl, /proc, /sys), to a JSON file every 2 s.
// This object reads that file, and sends changes back as allow-listed asiros-system: URLs,
// which run the same commands a user would type in the terminal.
Item {
    id: sys
    visible: false

    property var info: ({})
    property bool ready: false

    readonly property string stateFile: {
        var args = Qt.application.arguments;
        for (var i = 0; i < args.length; ++i) {
            if (args[i].indexOf("--asiros-state=") === 0)
                return args[i].substring("--asiros-state=".length);
        }
        return "";
    }

    function section(name) { return (ready && info[name]) ? info[name] : ({}); }

    readonly property var osInfo: section("os")
    // Running from the live ISO (asiros-system: /run/live/medium exists).
    readonly property bool isLive: osInfo.live === true
    readonly property var audio: section("audio")
    readonly property var net: section("net")
    readonly property var battery: section("battery")
    readonly property var security: section("security")

    readonly property real cpuPct: ready && info.cpu ? info.cpu.pct : 0
    readonly property real memPct: ready && info.mem ? info.mem.pct : 0
    readonly property real diskPct: ready && info.disk ? info.disk.pct : 0
    readonly property real volume: audio.ok ? audio.volume : 0
    readonly property bool muted: audio.muted === true
    readonly property string powerProfile: ready && info.powerProfile ? info.powerProfile : "unknown"

    // KWin virtual desktops. A click shows the new desktop at once (pendingDesktop) and the
    // bridge confirms it on its next read.
    readonly property var wm: section("wm")
    // Display path from asiros-system: "full" (GPU render node), "software" (no render node,
    // effects must stay off) or "minimal" (no DRM device). Shells gate blur and motion on it.
    readonly property var graphics: section("graphics")
    readonly property string graphicsTier: graphics.tier || "unknown"
    readonly property bool lowResource: graphics.softwareRendering === true
    property int pendingDesktop: 0
    readonly property int desktop: pendingDesktop > 0 ? pendingDesktop : (wm.desktop || 1)
    readonly property int desktops: wm.desktops || 4
    onWmChanged: pendingDesktop = 0

    function refresh() {
        if (stateFile === "")
            return;
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.responseText === "")
                return;
            try {
                sys.info = JSON.parse(xhr.responseText);
                sys.ready = true;
            } catch (e) {
                // Mid-write reads cannot happen (the bridge renames atomically); keep last state.
            }
        };
        xhr.open("GET", "file://" + stateFile);
        xhr.send();
    }

    function run(action) { Qt.openUrlExternally("asiros-system:" + action); }

    // 0..1; sent after the slider settles so dragging does not start one process per pixel.
    property real pendingVolume: -1
    function setVolume(v) { pendingVolume = Math.max(0, Math.min(1, v)); volumeDebounce.restart(); }
    function toggleMute() { run("mute/toggle"); }
    function setWifi(on) { run("wifi/" + (on ? "on" : "off")); }
    function power(what) { run("power/" + what); }   // lock | suspend | reboot | poweroff | logout
    function setPowerProfile(mode) { run("profile/" + mode); }   // power-saver | balanced | performance
    function setDesktop(n) { pendingDesktop = n; run("desktop/" + n); }
    function toggleOverview() { run("overview/toggle"); }        // AsirOS Overview effect (Meta+W)
    function tileWindow(side) { run("tile/" + side); }           // left | right | maximize

    Timer {
        id: volumeDebounce
        interval: 180
        onTriggered: {
            if (sys.pendingVolume >= 0)
                sys.run("volume/" + Math.round(sys.pendingVolume * 100));
        }
    }

    // Reading the file is cheap; polling faster than the bridge writes keeps the lag under ~3 s.
    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: sys.refresh()
    }
}
