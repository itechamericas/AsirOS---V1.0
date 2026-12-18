// AsirOS 1.0 — ADE Fusion Desktop Shell, entry point.
//
// The shell is a set of Wayland layer-shell surfaces managed natively by KWin:
//
//   this window       background layer: Fusion wallpaper, real XDG Desktop shortcuts, optional widgets
//   AsirTopBar        top layer, reserves top edge: Asir Menu, Asir Spaces, Clock, Tray & Quick Settings
//   AsirDock          top layer, adaptive taskbar (bottom/top/left/right): pinned/running apps & previews
//   AsirPopups        overlay layer while open: Application Menu, Command Center, Calendar, Notifications
//   AsirLiveLock      overlay layer, live session only: password-free lock screen
//   AsirTerminalWindow, AsirSettingsWindow, AsirWelcomeWindow
//                     native KWin-managed application windows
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
    title: "AsirOS Fusion Desktop"

    // ---- Live native Linux services ----------------------------------------------------
    SystemStatus { id: sys }            // /proc, /sys, network interfaces (native)
    TerminalSession { id: term }        // the user's login shell on a pseudo-terminal (native)
    DesktopTools { id: desk }           // clipboard history, XDG desktop shortcuts, recent & home search
    NotificationServer { id: notes }    // org.freedesktop.Notifications for this session
    AsirSystem { id: ubuntu }           // Linux CLI bridge: wpctl, nmcli, systemctl, busctl, kwin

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
    property string endSessionAction: ""   // logout | reboot | poweroff: AsirEndSessionDialog asks first
    property var recentApps: []
    readonly property bool popupOpen: launcherOpen || controlOpen || calendarOpen || notificationsOpen

    // Pop-ups float over application windows. When KWin is not blurring behind them
    // (software rendering, or blur turned off) a translucent tint lets window text show
    // through, so they switch to a near-opaque fill instead.
    property bool compositorBlur: WindowEffects.blurAvailable()
    readonly property bool solidPopups: !AsirTheme.blurEnabled || !compositorBlur
    readonly property color popupFill: AsirTheme.darkMode ? "#F40F1727" : "#F7FFFFFF"
    onPopupOpenChanged: if (popupOpen) compositorBlur = WindowEffects.blurAvailable()

    readonly property int topBarHeight: AsirTheme.easyMode ? 52 : 46
    readonly property int dockReserve: AsirTheme.dockSize + (AsirTheme.dockFloating ? 20 : 4)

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
    function recordRecentApp(appId) {
        if (!appId) return;
        var list = (recentApps || []).filter(function (x) { return x !== appId; });
        list.unshift(appId);
        if (list.length > 6) list = list.slice(0, 6);
        recentApps = list;
    }
    // Starts an installed application through /usr/libexec/asiros-launch (asiros-launch: URLs).
    function launchApp(appId) {
        recordRecentApp(appId);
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
        property string themeId: "fusion-midnight"
        property bool darkMode: true
        property bool autoThemeSchedule: false
        property string accent: "platinum"
        property bool blur: true
        property bool reducedMotion: false
        property real animationSpeed: 1.0
        property real textScale: 1.0
        property real transparencyLevel: 0.86
        property bool highContrast: false
        property bool easyMode: false
        property bool nightLight: false
        property bool showWidgets: false
        property bool welcomeShown: false
        property bool focusMode: false
        property bool edgeDock: false
        property bool dockFloating: true
        property string taskbarPosition: "bottom"
        property string taskbarDensity: "comfortable"
        property bool dockMagnify: false
    }
    // Window title bars are drawn by KWin from ~/.config/kdeglobals, not by the shell: hand it
    // the active theme's colours so they match the windows they sit on (and KDE apps follow).
    function hex6(c) {
        var s = c.toString();               // "#rrggbb", or "#aarrggbb" when not opaque
        return s.length === 9 ? s.substring(3) : s.substring(1, 7);
    }
    Timer {
        id: windowColorSync
        interval: 300
        onTriggered: shell.ubuntu.run("colors/" + (AsirTheme.darkMode ? "dark" : "light") + "/"
                                      + shell.hex6(AsirTheme.canvas) + "/" + shell.hex6(AsirTheme.textPrimary)
                                      + "/" + shell.hex6(AsirTheme.accent))
    }
    function applyLowResourceDefaults() {
        if (ubuntu.lowResource) {
            AsirTheme.blurEnabled = false;
            AsirTheme.reducedMotion = true;
        }
    }
    Component.onCompleted: {
        AsirTheme.setTheme(prefs.themeId || "fusion-midnight");
        AsirTheme.darkMode = prefs.darkMode;
        AsirTheme.autoThemeSchedule = prefs.autoThemeSchedule;
        AsirTheme.accentKey = prefs.accent || "platinum";
        AsirTheme.blurEnabled = prefs.blur;
        AsirTheme.reducedMotion = prefs.reducedMotion;
        AsirTheme.animationSpeed = prefs.animationSpeed;
        AsirTheme.textScale = prefs.textScale;
        AsirTheme.transparencyLevel = prefs.transparencyLevel;
        AsirTheme.highContrast = prefs.highContrast;
        AsirTheme.easyMode = prefs.easyMode;
        AsirTheme.nightLight = prefs.nightLight;
        AsirTheme.focusMode = prefs.focusMode;
        AsirTheme.edgeDock = prefs.edgeDock;
        AsirTheme.dockFloating = prefs.dockFloating;
        AsirTheme.taskbarPosition = prefs.taskbarPosition || "bottom";
        AsirTheme.taskbarDensity = prefs.taskbarDensity || "comfortable";
        AsirTheme.dockMagnify = prefs.dockMagnify;
        AsirTheme.applyScheduledTheme(shell.now.getHours());
        applyLowResourceDefaults();
        windowColorSync.restart();
        // Clean desktop by default: only auto-show Welcome on Live ISO sessions
        if (!prefs.welcomeShown && ubuntu.isLive)
            welcomeTimer.start();
    }
    Connections {
        target: ubuntu
        function onLowResourceChanged() { shell.applyLowResourceDefaults(); }
    }
    Connections {
        target: AsirTheme
        function onThemeIdChanged() { prefs.themeId = AsirTheme.themeId; windowColorSync.restart(); }
        function onDarkModeChanged() { prefs.darkMode = AsirTheme.darkMode; windowColorSync.restart(); }
        function onAutoThemeScheduleChanged() {
            prefs.autoThemeSchedule = AsirTheme.autoThemeSchedule;
            AsirTheme.applyScheduledTheme(shell.now.getHours());
        }
        function onAccentKeyChanged() { prefs.accent = AsirTheme.accentKey; windowColorSync.restart(); }
        function onBlurEnabledChanged() { prefs.blur = AsirTheme.blurEnabled; }
        function onReducedMotionChanged() { prefs.reducedMotion = AsirTheme.reducedMotion; }
        function onAnimationSpeedChanged() { prefs.animationSpeed = AsirTheme.animationSpeed; }
        function onTextScaleChanged() { prefs.textScale = AsirTheme.textScale; }
        function onTransparencyLevelChanged() { prefs.transparencyLevel = AsirTheme.transparencyLevel; }
        function onHighContrastChanged() { prefs.highContrast = AsirTheme.highContrast; }
        function onEasyModeChanged() { prefs.easyMode = AsirTheme.easyMode; }
        function onNightLightChanged() { prefs.nightLight = AsirTheme.nightLight; }
        function onFocusModeChanged() { prefs.focusMode = AsirTheme.focusMode; }
        function onEdgeDockChanged() { prefs.edgeDock = AsirTheme.edgeDock; }
        function onDockFloatingChanged() { prefs.dockFloating = AsirTheme.dockFloating; }
        function onTaskbarPositionChanged() { prefs.taskbarPosition = AsirTheme.taskbarPosition; }
        function onTaskbarDensityChanged() { prefs.taskbarDensity = AsirTheme.taskbarDensity; }
        function onDockMagnifyChanged() { prefs.dockMagnify = AsirTheme.dockMagnify; }
    }
    property alias showWidgets: prefs.showWidgets
    function finishWelcome() {
        prefs.welcomeShown = true;
        welcomeOpen = false;
    }
    Timer { id: welcomeTimer; interval: 1200; onTriggered: shell.welcomeOpen = true }

    // ---- Background --------------------------------------------------------------------
    AsirWallpaper {
        id: wallpaper
        anchors.fill: parent
    }

    // Real XDG Desktop shortcuts + Desktop right-click context menu
    AsirDesktopShortcuts {
        id: desktopIcons
        anchors.fill: parent
        shell: shell
    }

    // Optional desktop widgets (off by default — clean Fusion desktop)
    AsirDesktopWidgets {
        visible: shell.showWidgets && !AsirTheme.focusMode
        shell: shell
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 36
        anchors.topMargin: shell.topBarHeight + 28
    }

    // ---- Surfaces ----------------------------------------------------------------------
    AsirTopBar { shell: shell }
    AsirDock { shell: shell }
    AsirPopups { shell: shell }
    AsirTerminalWindow { shell: shell }
    AsirSettingsWindow { shell: shell }
    AsirWelcomeWindow { shell: shell }
    AsirLiveLock { shell: shell }
    AsirEndSessionDialog { shell: shell }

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
