"""Window chrome: AsirOS traffic-light title bars and lightweight window animations."""
from __future__ import annotations

import json
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
DECO = REPO_ROOT / "desktop/shell/native/decoration"


def read(rel: str) -> str:
    return (REPO_ROOT / rel).read_text(encoding="utf-8")


class DecorationTests(unittest.TestCase):
    def test_plugin_metadata(self) -> None:
        meta = json.loads((DECO / "asiros.json").read_text(encoding="utf-8"))
        self.assertEqual(meta["KPlugin"]["Id"], "org.asiros.decoration")
        self.assertTrue(meta["org.kde.kdecoration3"]["blur"])

    def test_traffic_lights_close_minimize_maximize(self) -> None:
        src = (DECO / "asirdecoration.cpp").read_text(encoding="utf-8")
        for colour in ("0xFF, 0x5F, 0x57", "0xFE, 0xBC, 0x2E", "0x28, 0xC8, 0x40"):
            self.assertIn(colour, src)
        self.assertIn("&Decoration::requestClose", src)
        self.assertIn("&Decoration::requestMinimize", src)
        self.assertIn("requestToggleMaximization", src)
        # Colours follow the Fusion theme written to kdeglobals by asiros-system colors/.
        self.assertIn('"activeBackground"', src)
        self.assertIn("QFileSystemWatcher", src)

    def test_built_with_the_native_shell_and_installed_as_a_kwin_plugin(self) -> None:
        top = read("desktop/shell/native/CMakeLists.txt")
        self.assertIn("add_subdirectory(decoration)", top)
        sub = (DECO / "CMakeLists.txt").read_text(encoding="utf-8")
        self.assertIn("qt6/plugins/org.kde.kdecoration3", sub)
        for rel in ("base/packages/desktop-shell-build.list", "packages/asiros-shell-native/debian/control",
                    "install.sh", ".github/workflows/ci.yml"):
            self.assertIn("libkdecorations3-dev", read(rel), rel)

    def test_kwin_uses_it_with_buttons_on_the_left(self) -> None:
        kwinrc = read("desktop/compositor/kwinrc.asiros")
        self.assertIn("library=org.asiros.decoration", kwinrc)
        self.assertIn("ButtonsOnLeft=XIA", kwinrc)


class AnimationTests(unittest.TestCase):
    def test_magic_lamp_minimize_and_maximize_morph(self) -> None:
        kwinrc = read("desktop/compositor/kwinrc.asiros")
        for line in ("magiclampEnabled=true", "squashEnabled=false", "maximizeEnabled=true", "scaleEnabled=true"):
            self.assertIn(line, kwinrc)

    def test_animations_forced_on_with_opengl_only(self) -> None:
        session = read("desktop/session/asiros-session")
        self.assertIn('"${ASIROS_GRAPHICS_TIER:-full}" == "full"', session)
        self.assertIn("export KWIN_EFFECTS_FORCE_ANIMATIONS=1", session)


if __name__ == "__main__":
    unittest.main()
