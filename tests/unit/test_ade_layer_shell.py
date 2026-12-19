"""ADE layer-shell desktop: top bar, dock and pop-ups around real KWin windows (Phase 4)."""
from __future__ import annotations

import importlib.machinery
import importlib.util
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
QML = REPO_ROOT / "desktop/shell/qml"


def read(rel: str) -> str:
    return (REPO_ROOT / rel).read_text(encoding="utf-8")


def packages(rel: str) -> set[str]:
    return {line.strip() for line in read(rel).splitlines() if line.strip() and not line.lstrip().startswith("#")}


def load_bridge():
    path = REPO_ROOT / "desktop/session/asiros-system"
    loader = importlib.machinery.SourceFileLoader("asiros_system_ls", str(path))
    spec = importlib.util.spec_from_loader("asiros_system_ls", loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class NativeQmlTypeTests(unittest.TestCase):
    def test_native_types_used_by_the_shell_are_registered(self) -> None:
        # A native class the QML creates by name but which lacks QML_ELEMENT makes the whole
        # shell fail to load: KWin runs, but the session is a black screen with a cursor.
        import re
        src = REPO_ROOT / "desktop/shell/native/src"
        qml = "\n".join(p.read_text(encoding="utf-8") for p in QML.glob("*.qml"))
        for header in sorted(src.glob("*.h")):
            text = header.read_text(encoding="utf-8")
            for name in re.findall(r"^class (\w+) : public QObject", text, re.M):
                used = re.search(rf"(?<![\w.]){name}\s*(\{{|\.)", qml)
                with self.subTest(type=name):
                    if used:
                        self.assertIn("QML_ELEMENT", text, f"{header.name}: {name} is used in QML")
                        self.assertIn("qqmlregistration.h", text)


class SessionEndTests(unittest.TestCase):
    def test_logout_quits_kwin_instead_of_killing_the_session(self) -> None:
        # terminate-session also kills sddm-helper: SDDM calls that a crash and never shows the
        # login screen again. Logout ends KWin, the session program, so SDDM sees a normal exit.
        bridge = load_bridge()
        calls = []
        bridge.run = lambda *cmd, **kw: calls.append(cmd) or None
        self.assertIsNone(bridge.end_session())   # no KWin on the bus: caller falls back
        self.assertIn("GetConnectionUnixProcessID", calls[0])
        text = read("desktop/session/asiros-system")
        self.assertIn('read(f"/proc/{pid}/comm") != "kwin_wayland"', text)
        self.assertIn("os.kill(pid, signal.SIGTERM)", text)
        self.assertLess(text.index("rc = end_session()"), text.index("argv = build_action(name, arg)"))
        self.assertIn("exec /usr/bin/kwin_wayland", read("desktop/session/asiros-session"))

    def test_a_desktop_that_cannot_load_does_not_restart_forever(self) -> None:
        shell = read("desktop/session/asiros-shell")
        self.assertIn("quick_failures >= 5", shell)
        self.assertLess(shell.index("quick_failures >= 5"), shell.index('exec "${QML_BIN}" /usr/share/asiros/ade/ShellRoot.qml'))


class LayerShellDesktopTests(unittest.TestCase):
    def test_session_runs_native_shell_with_fallback(self) -> None:
        shell = read("desktop/session/asiros-shell")
        self.assertIn("/usr/share/asiros/ade/AsirDesktop.qml", shell)
        self.assertIn("org/kde/layershell/qmldir", shell)
        self.assertIn("org/kde/taskmanager/qmldir", shell)
        self.assertIn("ShellRoot.qml", shell)  # single-window fallback stays

    def test_every_imported_module_ships(self) -> None:
        ade = packages("base/packages/desktop-ade.list")
        for pkg in ("layer-shell-qt", "qml6-module-org-kde-layershell", "qml6-module-org-kde-kirigami",
                    "qml6-module-qtcore", "libkf6windowsystem6", "plasma-workspace"):
            with self.subTest(pkg=pkg):
                self.assertIn(pkg, ade)
        self.assertIn("libkf6windowsystem-dev", packages("base/packages/desktop-shell-build.list"))

    def test_kwin_can_authorize_the_dock_task_list(self) -> None:
        desktop = read("desktop/session/org.asiros.shell.desktop")
        self.assertIn("Exec=/usr/libexec/asiros-shell-bin", desktop)
        self.assertIn("X-KDE-Wayland-Interfaces=org_kde_plasma_window_management", desktop)
        self.assertIn('setDesktopFileName(QStringLiteral("org.asiros.shell"))',
                      read("desktop/shell/native/src/main.cpp"))
        # Without the plasma- menu prefix KSycoca indexes no applications and KWin cannot find
        # the desktop file above, so the dock would get no windows.
        self.assertIn('export XDG_MENU_PREFIX="plasma-"', read("desktop/session/asiros-session"))
        build = read("scripts/build-rootfs.sh")
        self.assertIn("/usr/share/applications/org.asiros.shell.desktop", build)

    def test_ade_is_the_only_session(self) -> None:
        build = read("scripts/build-rootfs.sh")
        self.assertIn('rm -f "${ROOTFS}/usr/share/wayland-sessions/plasma.desktop"', build)

    def test_live_iso_never_auto_locks(self) -> None:
        conf = read("desktop/session/kscreenlockerrc.live")
        self.assertIn("Autolock=false", conf)
        self.assertIn("LockOnResume=false", conf)
        self.assertIn('"${ROOTFS}/etc/xdg/kscreenlockerrc"', read("scripts/build-rootfs.sh"))
        setup = read("installer/scripts/asiros-installer-target-setup")
        self.assertIn("/etc/xdg/kscreenlockerrc", setup)
        self.assertIn("Live screen-lock override still installed", setup)

    def test_workspace_and_overview_actions_are_allowlisted(self) -> None:
        build = load_bridge().build_action
        self.assertEqual(build("desktop", "2")[-3:], ["setCurrentDesktop", "i", "2"])
        self.assertEqual(build("overview", "toggle")[-1], "AsirOS Overview")
        for name, arg in [("desktop", "0"), ("desktop", "21"), ("desktop", "2;id"), ("overview", "on")]:
            with self.subTest(name=name, arg=arg):
                self.assertIsNone(build(name, arg))

    def test_desktop_components_exist(self) -> None:
        for name in ("AsirDesktop", "AsirTopBar", "AsirDock", "AsirDockItem", "AsirPopups", "AsirLauncher",
                     "AsirControlCenter", "AsirCalendar", "AsirTerminalWindow", "AsirSettingsWindow",
                     "AsirWelcomeWindow", "AsirDesktopWidgets", "AsirSessionButtons", "AsirSwitch"):
            with self.subTest(name=name):
                self.assertTrue((QML / f"{name}.qml").is_file())
                text = (QML / f"{name}.qml").read_text(encoding="utf-8")
                self.assertEqual(text.count("{"), text.count("}"), f"unbalanced braces in {name}.qml")

    def test_popups_stay_readable_without_compositor_blur(self) -> None:
        desktop = read("desktop/shell/qml/AsirDesktop.qml")
        self.assertIn("WindowEffects.blurAvailable()", desktop)
        self.assertIn("solidPopups", read("desktop/shell/qml/AsirPopups.qml"))
        self.assertIn("isEffectAvailable(KWindowEffects::BlurBehind)",
                      read("desktop/shell/native/src/windoweffects.cpp"))

    def test_launcher_and_dock_start_apps_through_asiros_launch(self) -> None:
        self.assertIn("closeAfterLaunch", read("desktop/shell/qml/AsirLauncher.qml"))
        self.assertIn("dock.shell.launchApp(id)", read("desktop/shell/qml/AsirDock.qml"))

    def test_live_lock_needs_no_password(self) -> None:
        desktop = read("desktop/shell/qml/AsirDesktop.qml")
        self.assertIn("AsirLiveLock { shell: shell }", desktop)
        self.assertIn("if (ubuntu.isLive)\n            liveLockOpen = true;", desktop)
        self.assertIn("buttons.shell.lockScreen()", read("desktop/shell/qml/AsirSessionButtons.qml"))
        lock = read("desktop/shell/qml/AsirLiveLock.qml")
        self.assertIn("LayerShell.Window.LayerOverlay", lock)
        self.assertIn("KeyboardInteractivityExclusive", lock)
        self.assertNotIn("password", lock.split("Window {", 1)[1].lower().replace("no password", ""))
        self.assertIn("osInfo.live === true", read("desktop/shell/qml/AsirSystem.qml"))
        shortcuts = read("desktop/session/kglobalshortcutsrc.live")
        self.assertIn("[ksmserver]", shortcuts)
        self.assertIn("Lock Session=none,", shortcuts)
        self.assertIn('/home/${ASIROS_LIVE_USER}/.config/kglobalshortcutsrc"', read("scripts/build-rootfs.sh"))

    def test_developer_card_links(self) -> None:
        card = read("desktop/shell/qml/AsirDeveloperCard.qml")
        self.assertIn('"Nesar Asir"', card)
        self.assertIn('"n.asir@it-americas.com"', card)
        self.assertIn('"https://www.linkedin.com/in/nesar-asir-714b25183"', card)
        self.assertIn('"https://github.com/itechamericas"', card)
        self.assertIn('label: "LinkedIn"', card)
        self.assertIn('label: "GitHub"', card)
        self.assertIn("AsirDeveloperCard", read("desktop/shell/qml/AsirSettingsWindow.qml"))
        welcome = read("desktop/shell/qml/AsirWelcomeWindow.qml")
        self.assertIn("visible: win.live", welcome)
        self.assertIn("AsirDeveloperCard", read("desktop/shell/qml/AsirLiveLock.qml"))


if __name__ == "__main__":
    unittest.main()
