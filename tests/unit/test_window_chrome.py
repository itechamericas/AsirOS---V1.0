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


class OverviewTests(unittest.TestCase):
    EFFECT = "desktop/compositor/effects/asiros-overview"

    def test_effect_package_metadata(self) -> None:
        meta = json.loads(read(f"{self.EFFECT}/metadata.json"))
        self.assertEqual(meta["KPlugin"]["Id"], "asiros-overview")
        self.assertEqual(meta["KPackageStructure"], "KWin/Effect")
        self.assertEqual(meta["X-Plasma-API"], "declarativescript")

    def test_replaces_stock_overview(self) -> None:
        kwinrc = read("desktop/compositor/kwinrc.asiros")
        self.assertIn("overviewEnabled=false", kwinrc)
        self.assertIn("asiros-overviewEnabled=true", kwinrc)
        qml = read(f"{self.EFFECT}/contents/ui/main.qml")
        self.assertIn('name: "AsirOS Overview"', qml)
        self.assertIn('sequence: "Meta+W"', qml)
        self.assertIn("ScreenEdgeHandler.TopLeftEdge", qml)
        # The top bar's Spaces button opens it through asiros-system.
        self.assertIn('"invokeShortcut", "s", "AsirOS Overview"', read("desktop/session/asiros-system"))

    def test_shell_surfaces_hidden_and_blur_skipped_in_software(self) -> None:
        qml = read(f"{self.EFFECT}/contents/ui/main.qml")
        self.assertIn("!entry.model.window.skipSwitcher", qml)
        self.assertIn("GraphicsInfo.Software", qml)
        self.assertIn("filter: search.text", qml)

    def test_installed_by_every_path(self) -> None:
        self.assertIn("effects/asiros-overview", read("scripts/build-rootfs.sh"))
        self.assertIn("effects/asiros-overview", read("scripts/refresh-ade-files.sh"))
        self.assertIn("effects/asiros-overview", read("scripts/build-packages.sh"))
        self.assertIn("usr/share/kwin-wayland/effects/", read("packages/asiros-compositor/debian/install"))


if __name__ == "__main__":
    unittest.main()
