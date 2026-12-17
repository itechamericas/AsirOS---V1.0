"""ADE system bridge: the shell shows and changes the real Ubuntu system (Phase 4)."""
from __future__ import annotations

import importlib.machinery
import importlib.util
import unittest
from pathlib import Path
from unittest import mock

REPO_ROOT = Path(__file__).resolve().parents[2]
BRIDGE = REPO_ROOT / "desktop/session/asiros-system"


def read(rel: str) -> str:
    return (REPO_ROOT / rel).read_text(encoding="utf-8")


def load_bridge():
    loader = importlib.machinery.SourceFileLoader("asiros_system", str(BRIDGE))
    spec = importlib.util.spec_from_loader("asiros_system", loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class SystemBridgeTests(unittest.TestCase):
    def setUp(self) -> None:
        self.bridge = load_bridge()

    def test_actions_map_to_ubuntu_commands(self) -> None:
        build = self.bridge.build_action
        self.assertEqual(build("volume", "40"),
                         ["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", "40%"])
        self.assertEqual(build("mute", "toggle"), ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
        self.assertEqual(build("wifi", "off"), ["nmcli", "radio", "wifi", "off"])
        for what in ("suspend", "reboot", "poweroff"):
            self.assertEqual(build("power", what), ["systemctl", what])
        with mock.patch.dict("os.environ", {"XDG_SESSION_ID": "3"}):
            self.assertEqual(build("power", "logout"), ["loginctl", "terminate-session", "3"])

    def test_anything_else_is_refused(self) -> None:
        build = self.bridge.build_action
        for name, arg in [("volume", "101"), ("volume", "-5"), ("volume", "40;id"), ("wifi", "toggle"),
                          ("power", "halt"), ("power", "reboot --force"), ("exec", "sh"), ("", "")]:
            with self.subTest(name=name, arg=arg):
                self.assertIsNone(build(name, arg))
        with mock.patch.dict("os.environ", {}, clear=True):
            self.assertIsNone(build("power", "logout"))
        with mock.patch.object(self.bridge.subprocess, "run") as run:
            self.assertEqual(self.bridge.action("asiros-system:exec/sh"), 2)
            self.assertEqual(self.bridge.action("http://example/volume/10"), 2)
            run.assert_not_called()

    def test_bridge_never_uses_a_shell(self) -> None:
        source = BRIDGE.read_text(encoding="utf-8")
        self.assertNotIn("shell=True", source)
        self.assertNotIn("os.system", source)
        self.assertTrue(source.startswith("#!/usr/bin/python3\n"))

    def test_session_starts_bridge_and_shell_reads_it(self) -> None:
        session = read("desktop/session/asiros-shell")
        self.assertIn('/usr/libexec/asiros-system state "${STATE_FILE}" &', session)
        self.assertIn('-- "--asiros-state=${STATE_FILE}"', session)
        handler = read("desktop/session/asiros-system.desktop")
        self.assertIn("Exec=/usr/libexec/asiros-system action %u", handler)
        self.assertIn("x-scheme-handler/asiros-system=asiros-system.desktop", read("desktop/session/ade-mimeapps.list"))
        build = read("scripts/build-rootfs.sh")
        for target in ("/usr/libexec/asiros-system", "/usr/share/applications/asiros-system.desktop",
                       "/usr/share/asiros/ade/AsirSystem.qml"):
            self.assertIn(target, build)

    def test_shell_controls_are_wired_to_the_system(self) -> None:
        shell = read("desktop/shell/qml/ShellRoot.qml")
        self.assertIn("AsirSystem { id: sys }", shell)
        self.assertIn("readonly property real volumeLevel: sys.volume", shell)
        self.assertIn("onMoved: sys.setVolume(value)", shell)
        self.assertIn("sys.setWifi(", shell)
        self.assertIn("sys.power(modelData.id)", shell)
        # Security panel reports measured state, not fixed "ok: true" claims.
        self.assertNotIn('v: "Enforcing", ok: true', shell)
        self.assertIn("sys.security.firewall", shell)


if __name__ == "__main__":
    unittest.main()
