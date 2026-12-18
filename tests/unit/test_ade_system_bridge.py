"""ADE system bridge: the shell shows and changes the real Ubuntu system (Phase 4)."""
from __future__ import annotations

import importlib.machinery
import importlib.util
import re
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
        for target in ("/usr/libexec/asiros-system", "/usr/share/applications/asiros-system.desktop"):
            self.assertIn(target, build)
        # Every shell QML file (AsirSystem.qml included) is installed to /usr/share/asiros/ade.
        self.assertIn('for qml in "${REPO_ROOT}"/desktop/shell/qml/*.qml; do', build)
        self.assertIn('"${ROOTFS}/usr/share/asiros/ade/$(basename "${qml}")"', build)
        self.assertTrue((REPO_ROOT / "desktop/shell/qml/AsirSystem.qml").is_file())

    def test_shell_controls_are_wired_to_the_system(self) -> None:
        shell = read("desktop/shell/qml/ShellRoot.qml")
        # Grok's native SystemStatus owns "sys"; the asiros-system bridge is "ubuntu".
        self.assertIn("AsirSystem { id: ubuntu }", shell)
        self.assertIn("readonly property real volumeLevel: ubuntu.volume", shell)
        self.assertIn("onMoved: ubuntu.setVolume(value)", shell)
        self.assertIn("ubuntu.setWifi(", shell)
        self.assertIn("ubuntu.power(modelData.id)", shell)
        self.assertIn("ubuntu.security.firewall", shell)

    def test_shell_qml_ids_are_unique(self) -> None:
        # QML refuses to load a file with a duplicate id, and the whole shell then fails to start.
        for path in sorted((REPO_ROOT / "desktop/shell/qml").glob("*.qml")):
            rel = path.relative_to(REPO_ROOT).as_posix()
            ids = re.findall(r"\bid:\s*([A-Za-z_][A-Za-z0-9_]*)\s*(?:[;}\n])", read(rel))
            dupes = sorted({i for i in ids if ids.count(i) > 1})
            with self.subTest(file=rel):
                self.assertEqual(dupes, [], f"duplicate QML ids in {rel}")

    def test_shell_has_no_merge_leftovers(self) -> None:
        for rel in ("desktop/shell/qml/ShellRoot.qml", "scripts/build-rootfs.sh"):
            text = read(rel)
            with self.subTest(file=rel):
                self.assertIsNone(re.search(r"^(<<<<<<<|=======|>>>>>>>)( |$)", text, re.M))
        shell = read("desktop/shell/qml/ShellRoot.qml")
        self.assertIn("TerminalSession {", shell)      # Grok's real PTY terminal
        self.assertIn("id: terminalWin", shell)
        self.assertEqual(shell.count("{") , shell.count("}"))

    def test_power_lock_and_profile_actions_are_allowlisted(self) -> None:
        self.assertEqual(self.bridge.build_action("power", "lock")[:2], ["loginctl", "lock-session"])
        for mode in ("power-saver", "balanced", "performance"):
            self.assertEqual(self.bridge.build_action("profile", mode), ["powerprofilesctl", "set", mode])
        self.assertIsNone(self.bridge.build_action("profile", "turbo;rm -rf /"))
        self.assertEqual(self.bridge.build_action("display", "150"), ["kscreen-doctor", "output.1.scale.1.5"])
        self.assertEqual(self.bridge.build_action("gesture", "on")[-1], "true")
        self.assertIsNone(self.bridge.build_action("open", "/etc/shadow"))
        self.assertEqual(self.bridge.build_action("open", "/home/asir/notes.txt"),
                         ["gio", "open", "/home/asir/notes.txt"])
        shot = self.bridge.build_action("shot", "full")
        self.assertEqual(shot[:4], ["spectacle", "--fullscreen", "--background", "--nonotify"])
        self.assertEqual(self.bridge.build_action("tile", "left")[-1], "Window Quick Tile Left")
        self.assertEqual(self.bridge.build_action("tile", "right")[-1], "Window Quick Tile Right")
        self.assertIsNone(self.bridge.build_action("tile", "up"))
        comp = self.bridge.compliance()
        self.assertTrue(comp["zeroTelemetry"])
        self.assertIn("auditd", comp)
        self.assertIn("unattendedUpgrades", comp)
        self.assertIn("luksEncryption", comp)

    def test_recovery_grub_and_security_scan_wired(self) -> None:
        self.assertIn('GRUB_DISABLE_RECOVERY: "false"', read("installer/calamares/modules/grubcfg.conf"))
        scan = read("scripts/scan-iso-security.sh")
        self.assertIn("set -euo pipefail", scan)
        self.assertIn("grype", scan)
        self.assertIn("trivy", scan)
        self.assertIn("security-scan:", read("Makefile"))
        sign = read("scripts/sign-release.sh")
        self.assertIn("ASIROS_RELEASE_GPG_KEY", sign)
        self.assertIn("sha256sum -c", sign)
        self.assertIn("release-sign:", read("Makefile"))
        shell = read("desktop/shell/qml/ShellRoot.qml")
        self.assertIn("ubuntu.setPowerProfile(modelData.id)", shell)
        self.assertIn('{ id: "lock",', shell)

    def test_live_session_never_starts_the_password_locker(self) -> None:
        build = self.bridge.build_action
        with mock.patch.object(self.bridge, "is_live", return_value=True):
            self.assertIsNone(build("power", "lock"))
        with mock.patch.object(self.bridge, "is_live", return_value=False), \
                mock.patch.dict("os.environ", {"XDG_SESSION_ID": "3"}):
            self.assertEqual(build("power", "lock"), ["loginctl", "lock-session", "3"])
        self.assertIn('"live": is_live(),', read("desktop/session/asiros-system"))

    def test_display_setup_picks_largest_mode_up_to_4k(self) -> None:
        def mode(mid, w, h, hz=60.0):
            return {"id": mid, "refreshRate": hz, "size": {"width": w, "height": h}}
        hyperv = [{"name": "Virtual-1", "connected": True, "enabled": True,
                   "modes": [mode("1", 1024, 768), mode("2", 1920, 1080), mode("3", 3840, 2160),
                             mode("4", 7680, 4320)]}]
        self.assertEqual(self.bridge.pick_display_mode(hyperv), ("Virtual-1", "3", 2))
        qemu = [{"name": "off", "connected": True, "enabled": False, "modes": [mode("9", 3840, 2160)]},
                {"name": "Virtual-1", "connected": True, "enabled": True,
                 "modes": [mode("1", 1280, 800), mode("2", 2560, 1600)]}]
        self.assertEqual(self.bridge.pick_display_mode(qemu), ("Virtual-1", "2", 1.5))
        small = [{"name": "Virtual-1", "connected": True, "enabled": True, "modes": [mode("1", 1920, 1080)]}]
        self.assertEqual(self.bridge.pick_display_mode(small), ("Virtual-1", "1", 1))
        self.assertIsNone(self.bridge.pick_display_mode([]))

    def test_display_setup_leaves_real_monitors_and_user_choices_alone(self) -> None:
        with mock.patch.object(self.bridge, "virtualization", return_value="none"), \
                mock.patch.object(self.bridge, "run") as run:
            self.assertEqual(self.bridge.display_setup(), 0)
            run.assert_not_called()
        shell = read("desktop/session/asiros-shell")
        self.assertIn("/usr/libexec/asiros-system display-setup", shell)
        self.assertIn("libkscreen-bin", read("base/packages/desktop-ade.list").split())

        # Command Center brightness + airplane actions and 9 Official Themes
        self.assertEqual(self.bridge.build_action("airplane", "on"), ["rfkill", "block", "all"])
        self.assertEqual(self.bridge.build_action("airplane", "off"), ["rfkill", "unblock", "all"])
        self.assertEqual(self.bridge.build_action("brightness", "75"), ["brightnessctl", "set", "75%"])
        self.assertIsNone(self.bridge.build_action("brightness", "200"))
        theme_qml = read("desktop/design-system/qml/AsirDesign/AsirTheme.qml")
        for tid in ("aurora", "pearl", "obsidian", "emerald", "sapphire", "sandstone", "crimson", "monochrome", "glass"):
            self.assertIn(f'"{tid}"', theme_qml)

if __name__ == "__main__":
    unittest.main()
