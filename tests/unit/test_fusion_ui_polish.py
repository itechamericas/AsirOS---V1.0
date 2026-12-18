"""Fusion UI polish: title bars follow the theme, Wi-Fi only with a Wi-Fi card, themed buttons."""
from __future__ import annotations

import configparser
import importlib.machinery
import importlib.util
import os
import re
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REPO_ROOT = Path(__file__).resolve().parents[2]
QML = REPO_ROOT / "desktop/shell/qml"


def load_bridge():
    path = REPO_ROOT / "desktop/session/asiros-system"
    loader = importlib.machinery.SourceFileLoader("asiros_system_polish", str(path))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def read_kde(path: Path) -> configparser.ConfigParser:
    cfg = configparser.ConfigParser(interpolation=None, strict=False, delimiters=("=",))
    cfg.optionxform = str
    cfg.read(path, encoding="utf-8")
    return cfg


class WindowColorTests(unittest.TestCase):
    def setUp(self) -> None:
        self.bridge = load_bridge()
        self.tmp = tempfile.TemporaryDirectory()
        root = Path(self.tmp.name)
        self.config = root / "config"
        schemes = root / "schemes"
        schemes.mkdir()
        (schemes / "BreezeDark.colors").write_text(
            "[General]\nName=Breeze Dark\n\n[Colors:Window]\nBackgroundNormal=32,35,38\n"
            "[Colors:Selection]\nBackgroundNormal=61,174,233\n[WM]\nactiveBackground=49,54,59\n",
            encoding="utf-8")
        self.bridge.COLOR_SCHEMES = str(schemes)
        self.env = mock.patch.dict(os.environ, {"XDG_CONFIG_HOME": str(self.config)})
        self.env.start()
        self.run = mock.patch.object(self.bridge.subprocess, "run")
        self.run.start()

    def tearDown(self) -> None:
        self.run.stop()
        self.env.stop()
        self.tmp.cleanup()

    def test_title_bar_takes_the_theme_colours_and_keeps_other_settings(self) -> None:
        self.config.mkdir()
        (self.config / "kdeglobals").write_text("[KDE]\nSingleClick=false\n", encoding="utf-8")
        self.assertEqual(self.bridge.window_colors("dark/0b111e/f8fafc/60a5fa"), 0)
        cfg = read_kde(self.config / "kdeglobals")
        self.assertEqual(cfg["KDE"]["SingleClick"], "false")
        self.assertEqual(cfg["WM"]["activeBackground"], "11,17,30")
        self.assertEqual(cfg["WM"]["activeForeground"], "248,250,252")
        self.assertEqual(cfg["Colors:Header"]["BackgroundNormal"], "11,17,30")
        self.assertEqual(cfg["Colors:Header][Inactive"]["BackgroundNormal"], "11,17,30")
        self.assertEqual(cfg["Colors:Window"]["BackgroundNormal"], "32,35,38")  # from Breeze Dark
        self.assertEqual(cfg["Colors:Selection"]["BackgroundNormal"], "96,165,250")
        self.assertIn("[Colors:Header][Inactive]", (self.config / "kdeglobals").read_text(encoding="utf-8"))

    def test_bad_arguments_are_refused(self) -> None:
        for arg in ("dark/0b111e/f8fafc", "sepia/000000/ffffff/000000", "dark/0b111e/f8fafc/60a5fa;rm"):
            self.assertEqual(self.bridge.window_colors(arg), 2)
        self.assertFalse((self.config / "kdeglobals").exists())

    def test_action_url_reaches_window_colors(self) -> None:
        with mock.patch.object(self.bridge, "window_colors", return_value=0) as wc:
            self.bridge.action("asiros-system:colors/light/edf1f7/0f172a/0369a1")
        wc.assert_called_once_with("light/edf1f7/0f172a/0369a1")

    def test_shell_syncs_colours_on_theme_change(self) -> None:
        desktop = (QML / "AsirDesktop.qml").read_text(encoding="utf-8")
        self.assertIn('shell.ubuntu.run("colors/"', desktop)
        for signal in ("onThemeIdChanged", "onDarkModeChanged", "onAccentKeyChanged"):
            line = next(l for l in desktop.splitlines() if f"function {signal}()" in l)
            self.assertIn("windowColorSync.restart()", line)


class QuickSettingsTests(unittest.TestCase):
    def test_wifi_controls_need_a_wifi_device(self) -> None:
        bridge = (REPO_ROOT / "desktop/session/asiros-system").read_text(encoding="utf-8")
        self.assertEqual(bridge.count('"wifiDevice": any(i["type"] == "wifi" for i in interfaces)'), 2)
        cc = (QML / "AsirControlCenter.qml").read_text(encoding="utf-8")
        self.assertIn("visible: cc.ubuntu.net.wifiDevice === true", cc)
        self.assertIn("ubuntu.net.wifiDevice === true", (QML / "ShellRoot.qml").read_text(encoding="utf-8"))

    def test_tile_icons_are_symbolic(self) -> None:
        cc = (QML / "AsirControlCenter.qml").read_text(encoding="utf-8")
        for icon in re.findall(r'(?<!=== )"([a-z0-9-]+)"', "\n".join(l for l in cc.splitlines() if "icon:" in l)):
            if icon != "preferences-system-bluetooth":
                self.assertTrue(icon.endswith("-symbolic"), icon)
        self.assertNotIn('label: "TL"', cc)

    def test_settings_uses_themed_buttons(self) -> None:
        settings = (QML / "AsirSettingsWindow.qml").read_text(encoding="utf-8")
        self.assertIsNone(re.search(r"(?<![A-Za-z])Button \{", settings))
        button = (REPO_ROOT / "desktop/design-system/qml/AsirDesign/AsirButton.qml").read_text(encoding="utf-8")
        self.assertIn("checkable && checked", button)

    def test_dock_has_one_terminal(self) -> None:
        dock = (QML / "AsirDock.qml").read_text(encoding="utf-8")
        self.assertNotIn('"org.kde.konsole.desktop"', dock)
        self.assertIn('label: "Terminal"', dock)

    def test_live_logout_starts_the_live_session_again(self) -> None:
        conf = (REPO_ROOT / "desktop/sddm/20-asiros-live-autologin.conf").read_text(encoding="utf-8")
        self.assertIn("Relogin=true", conf)


class EndSessionAndLogoTests(unittest.TestCase):
    def test_power_actions_ask_first_like_ubuntu(self) -> None:
        dialog = (QML / "AsirEndSessionDialog.qml").read_text(encoding="utf-8")
        self.assertIn("property int remaining: 60", dialog)
        for text in ("will power off automatically in", "will restart automatically in",
                     "will be logged out automatically in"):
            self.assertIn(text, dialog)
        self.assertIn("Keys.onEscapePressed: dlg.cancel()", dialog)
        buttons = (QML / "AsirSessionButtons.qml").read_text(encoding="utf-8")
        self.assertIn("buttons.shell.endSessionAction = modelData.id", buttons)
        desktop = (QML / "AsirDesktop.qml").read_text(encoding="utf-8")
        self.assertIn("AsirEndSessionDialog { shell: shell }", desktop)

    def test_logo_is_never_stretched(self) -> None:
        for path in QML.glob("*.qml"):
            text = path.read_text(encoding="utf-8")
            for block in re.findall(r"Image \{(.*?)\n\s*\}", text, re.S):
                if "asiros-logo" in block:
                    self.assertIn("PreserveAspectFit", block, path.name)
        build = (REPO_ROOT / "scripts/build-rootfs.sh").read_text(encoding="utf-8")
        self.assertNotIn("-w 160 -h 160", build)
        branding = (REPO_ROOT / "installer/calamares/branding/asiros/branding.desc").read_text(encoding="utf-8")
        self.assertIn("asiros-logo-square.svg", branding)
        self.assertTrue((REPO_ROOT / "branding/logos/asiros-logo-square.svg").is_file())

    def test_launcher_rescans_apps_when_opened(self) -> None:
        launcher = (QML / "AsirLauncher.qml").read_text(encoding="utf-8")
        self.assertIn("grid.refresh()", launcher)


if __name__ == "__main__":
    unittest.main()
