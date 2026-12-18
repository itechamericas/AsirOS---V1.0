// AsirOS 1.0 — ADE desktop shell (Dawn), entry point.
//
// The shell is a set of Wayland layer-shell surfaces, the way Plasma and other desktops build
// theirs: KWin keeps them in their own layers, so application windows are never hidden behind
// the shell and never cover the top bar or the dock.
//
//   this window       background layer: wallpaper and desktop widgets
//   AsirTopBar        top layer, reserves the top edge: launcher, workspaces, clock, status
//   AsirDock          top layer, reserves the bottom edge: pinned and running applications
//   AsirPopups        overlay layer while open: launcher, control center, calendar
//   AsirLiveLock      overlay layer, live session only: password-free lock screen
//   AsirTerminalWindow, AsirSettingsWindow, AsirWelcomeWindow
//                     ordinary windows, managed by KWin like any application
//
// Run by /usr/libexec/asiros-shell through /usr/libexec/asiros-shell-bin. ShellRoot.qml is the
// single-window shell used when the layer-shell QML module is missing.
import QtQuick
import QtQuick.Window
import QtCore
import org.kde.layershell 1.0 as LayerShell
import AsirDesign 1.0
import AsirOS 1.0

Window {
    id: shell

    LayerShell.Window.scope: "asiros-desktop"
    LayerShell.Window.layer: LayerShell.Window.LayerBackground
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom
                               | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone

    visible: true
    width: Screen.width > 0 ? Screen.width : 1280
    height: Screen.height > 0 ? Screen.height : 800
    color: AsirTheme.canvas
    title: "AsirOS Desktop"

    // ---- Live system -------------------------------------------------------------------
    SystemStatus { id: sys }            // /proc, /sys, network interfaces (native)
    TerminalSession { id: term }        // the user's login shell on a pseudo-terminal (native)
    DesktopTools { id: desk }           // clipboard history and home-directory search
    NotificationServer { id: notes }    // org.freedesktop.Notifications for this session
    AsirSystem { id: ubuntu }           // Ubuntu CLI bridge: wpctl, nmcli, systemctl, busctl

    readonly property alias sys: sys
    readonly property alias term: term
    readonly property alias desk: desk
    readonly property alias notes: notes
    readonly property alias ubuntu: ubuntu

    // ---- Shell state -------------------------------------------------------------------
    property bool launcherOpen: false
    property bool controlOpen: false
    property bool calendarOpen: false
    property bool notificationsOpen: false
    property bool terminalOpen: false
    property bool settingsOpen: false
    property string settingsPage: "appearance"
    property bool welcomeOpen: false
    property bool liveLockOpen: false
    readonly property bool popupOpen: launcherOpen || controlOpen || calendarOpen || notificationsOpen

    // Pop-ups float over application windows. When KWin is not blurring behind them
    // (software rendering, or blur turned off) a translucent tint lets window text show
    // through, so they switch to a near-opaque fill instead.
    property bool compositorBlur: WindowEffects.blurAvailable()
    readonly property bool solidPopups: !AsirTheme.blurEnabled || !compositorBlur
    readonly property color popupFill: AsirTheme.darkMode ? "#F2101828" : "#F5FFFFFF"
    onPopupOpenChanged: if (popupOpen) compositorBlur = WindowEffects.blurAvailable()

    readonly property int topBarHeight: 48      // reserved at the top (bar + margins)
    readonly property int dockReserve: 84       // reserved at the bottom (dock + margins)

    property date now: new Date()
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            shell.now = new Date();
            AsirTheme.applyScheduledTheme(shell.now.getHours());
        }
    }

    function closePopups() {
        launcherOpen = false;
        controlOpen = false;
        calendarOpen = false;
        notificationsOpen = false;
    }
    function togglePopup(name) {
        var open = {
            launcher: launcherOpen,
            control: controlOpen,
            calendar: calendarOpen,
            notifications: notificationsOpen
        }[name];
        closePopups();
        if (!open) {
            if (name === "launcher") launcherOpen = true;
            else if (name === "control") controlOpen = true;
            else if (name === "calendar") calendarOpen = true;
            else if (name === "notifications") notificationsOpen = true;
        }
    }
    // Starts an installed application through /usr/libexec/asiros-launch (asiros-launch: URLs).
    function launchApp(appId) {
        closePopups();
        Qt.openUrlExternally("asiros-launch:" + appId);
    }
    function toggleTerminal() {
        closePopups();
        terminalOpen = !terminalOpen;
    }
    // Live session: AsirOS's own password-free lock screen (the live account has no password,
    // so KDE's locker could not be unlocked). Installed systems: KDE's locker via logind.
    function lockScreen() {
        closePopups();
        if (ubuntu.isLive)
            liveLockOpen = true;
        else
            ubuntu.power("lock");
    }
    function openSettings(page) {
        closePopups();
        settingsPage = page || "appearance";
        settingsOpen = true;
    }

    // ---- Preferences (~/.config/asiros/ade.conf via XDG_CONFIG_HOME) -------------------
    Settings {
        id: prefs
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/asiros/ade.conf"
        category: "Appearance"
        property string themeId: "aurora"
        property bool darkMode: true
        property bool autoThemeSchedule: false
        property string accent: "sapphire"
        property bool blur: true
        property bool reducedMotion: false
        property bool nightLight: false
        property bool showWidgets: true
        property bool welcomeShown: false
        property bool focusMode: false
        property bool edgeDock: false
        property bool dockFloating: true
        property int dockSize: 62
        property bool dockMagnify: true
    }
    function applyLowResourceDefaults() {
        if (ubuntu.lowResource) {
            AsirTheme.blurEnabled = false;
            AsirTheme.reducedMotion = true;
        }
    }
    Component.onCompleted: {
        AsirTheme.setTheme(prefs.themeId || "aurora");
        AsirTheme.darkMode = prefs.darkMode;
        AsirTheme.autoThemeSchedule = prefs.autoThemeSchedule;
        AsirTheme.accentKey = prefs.accent;
        AsirTheme.blurEnabled = prefs.blur;
        AsirTheme.reducedMotion = prefs.reducedMotion;
        AsirTheme.nightLight = prefs.nightLight;
        AsirTheme.focusMode = prefs.focusMode;
        AsirTheme.edgeDock = prefs.edgeDock;
        AsirTheme.dockFloating = prefs.dockFloating;
        AsirTheme.dockSize = prefs.dockSize;
        AsirTheme.dockMagnify = prefs.dockMagnify;
        AsirTheme.applyScheduledTheme(shell.now.getHours());
        applyLowResourceDefaults();
        if (!prefs.welcomeShown)
            welcomeTimer.start();
    }
    Connections {
        target: ubuntu
        function onLowResourceChanged() { shell.applyLowResourceDefaults(); }
    }
    Connections {
        target: AsirTheme
        function onThemeIdChanged() { prefs.themeId = AsirTheme.themeId; }
        function onDarkModeChanged() { prefs.darkMode = AsirTheme.darkMode; }
        function onAutoThemeScheduleChanged() {
            prefs.autoThemeSchedule = AsirTheme.autoThemeSchedule;
            AsirTheme.applyScheduledTheme(shell.now.getHours());
        }
        function onAccentKeyChanged() { prefs.accent = AsirTheme.accentKey; }
        function onBlurEnabledChanged() { prefs.blur = AsirTheme.blurEnabled; }
        function onReducedMotionChanged() { prefs.reducedMotion = AsirTheme.reducedMotion; }
        function onNightLightChanged() { prefs.nightLight = AsirTheme.nightLight; }
        function onFocusModeChanged() { prefs.focusMode = AsirTheme.focusMode; }
        function onEdgeDockChanged() { prefs.edgeDock = AsirTheme.edgeDock; }
        function onDockFloatingChanged() { prefs.dockFloating = AsirTheme.dockFloating; }
        function onDockSizeChanged() { prefs.dockSize = AsirTheme.dockSize; }
        function onDockMagnifyChanged() { prefs.dockMagnify = AsirTheme.dockMagnify; }
    }
    property alias showWidgets: prefs.showWidgets
    function finishWelcome() {
        prefs.welcomeShown = true;
        welcomeOpen = false;
    }
    // First login: greet once the desktop has settled.
    Timer { id: welcomeTimer; interval: 1200; onTriggered: shell.welcomeOpen = true }

    // ---- Background --------------------------------------------------------------------
    AsirWallpaper {
        id: wallpaper
        anchors.fill: parent
    }

    MouseArea {
        anchors.fill: parent
        onClicked: shell.closePopups()
    }

    AsirDesktopWidgets {
        visible: shell.showWidgets && !AsirTheme.focusMode
        shell: shell
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: 40
        anchors.topMargin: shell.topBarHeight + 36
    }

    // ---- Surfaces ----------------------------------------------------------------------
    AsirTopBar { shell: shell }
    AsirDock { shell: shell }
    AsirPopups { shell: shell }
    AsirTerminalWindow { shell: shell }
    AsirSettingsWindow { shell: shell }
    AsirWelcomeWindow { shell: shell }
    AsirLiveLock { shell: shell }

    // Night light: a warm tint over everything that lets input pass through.
    Window {
        transientParent: null
        LayerShell.Window.scope: "asiros-nightlight"
        LayerShell.Window.layer: LayerShell.Window.LayerOverlay
        LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom
                                   | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
        LayerShell.Window.exclusionZone: -1
        LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
        flags: Qt.WindowTransparentForInput | Qt.FramelessWindowHint
        visible: AsirTheme.nightLight
        color: "#1FFF9E40"
        width: shell.width
        height: shell.height
    }
}
