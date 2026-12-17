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
        self.assertEqual(build("overview", "toggle")[-1], "Overview")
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


if __name__ == "__main__":
    unittest.main()
