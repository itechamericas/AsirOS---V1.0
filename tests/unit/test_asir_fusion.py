"""Unit tests for the AsirOS ADE V1.0 — Asir Fusion Desktop design system, shell, and native apps."""
from __future__ import annotations

import importlib.machinery
import importlib.util
import json
from pathlib import Path
import unittest

REPO_ROOT = Path(__file__).resolve().parents[2]
DESIGN_DIR = REPO_ROOT / "desktop/design-system/qml/AsirDesign"
SHELL_QML = REPO_ROOT / "desktop/shell/qml"


def load_system_bridge():
    path = REPO_ROOT / "desktop/session/asiros-system"
    loader = importlib.machinery.SourceFileLoader("asiros_system_fusion", str(path))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


class TestAsirFusion(unittest.TestCase):
    def test_five_official_fusion_themes_and_easy_mode_in_theme_singleton(self) -> None:
        theme = (DESIGN_DIR / "AsirTheme.qml").read_text(encoding="utf-8")
        for tid in (
            "fusion-light",
            "fusion-midnight",
            "fusion-aurora",
            "fusion-graphite",
            "fusion-adaptive",
        ):
            self.assertIn(f'id: "{tid}"', theme)
        for prop in (
            "property bool easyMode",
            "property string taskbarPosition",
            "property string taskbarDensity",
            "property real animationSpeed",
            "property real textScale",
            "property bool highContrast",
            "function setAdaptiveAccent",
        ):
            self.assertIn(prop, theme)

    def test_fusion_design_system_reusable_components_registered(self) -> None:
        qmldir = (DESIGN_DIR / "qmldir").read_text(encoding="utf-8")
        for comp in (
            "AsirTheme",
            "AsirSurface",
            "AsirButton",
            "AsirWallpaper",
            "AsirGlass",
            "AsirSearchField",
            "AsirToggle",
            "AsirSlider",
            "AsirDialog",
            "AsirEmptyState",
            "AsirContextMenu",
        ):
            self.assertIn(comp, qmldir)
            self.assertTrue((DESIGN_DIR / f"{comp}.qml").exists())

    def test_tokens_json_declares_all_five_fusion_themes(self) -> None:
        tokens = json.loads((REPO_ROOT / "desktop/design-system/tokens/tokens.json").read_text(encoding="utf-8"))
        for key in ("light", "dark", "fusion-light", "fusion-midnight", "fusion-aurora", "fusion-graphite", "fusion-adaptive"):
            self.assertIn(key, tokens["themes"])

    def test_adaptive_taskbar_supports_all_four_edges_and_window_previews(self) -> None:
        dock = (SHELL_QML / "AsirDock.qml").read_text(encoding="utf-8")
        item = (SHELL_QML / "AsirDockItem.qml").read_text(encoding="utf-8")
        for anchor in ("AnchorBottom", "AnchorTop", "AnchorLeft", "AnchorRight"):
            self.assertIn(anchor, dock)
        self.assertIn("AsirTheme.taskbarPosition", dock)
        self.assertIn("previewPopup", item)
        self.assertIn("snapLeftRequested", item)
        self.assertIn("snapRightRequested", item)
        self.assertIn("AsirTheme.easyMode", item)

    def test_clean_desktop_with_real_shortcuts_and_context_menu(self) -> None:
        desktop = (SHELL_QML / "AsirDesktop.qml").read_text(encoding="utf-8")
        shortcuts = (SHELL_QML / "AsirDesktopShortcuts.qml").read_text(encoding="utf-8")
        self.assertIn("property bool showWidgets: false", desktop)
        self.assertIn("AsirDesktopShortcuts", desktop)
        self.assertIn("desktopEntries()", shortcuts)
        self.assertIn("createDesktopFolder", shortcuts)
        self.assertIn("AsirContextMenu", shortcuts)

    def test_application_menu_has_intelligence_recent_files_and_real_apps(self) -> None:
        launcher = (SHELL_QML / "AsirLauncher.qml").read_text(encoding="utf-8")
        self.assertIn("AsirAppGrid", launcher)
        self.assertIn("recentFiles()", launcher)
        self.assertIn("recentApps", launcher)
        self.assertIn("AsirSessionButtons", launcher)
        self.assertIn("Asir Intelligence", launcher)

    def test_asir_spaces_and_asir_snap_actions(self) -> None:
        topbar = (SHELL_QML / "AsirTopBar.qml").read_text(encoding="utf-8")
        cc = (SHELL_QML / "AsirControlCenter.qml").read_text(encoding="utf-8")
        self.assertIn('["Work", "Dev", "Learn", "Personal"]', topbar)
        self.assertIn("Asir Snap", cc)
        self.assertIn("Asir Protect", cc)
        self.assertIn("Easy Mode", cc)

        bridge = load_system_bridge()
        for layout in ("left", "right", "top", "bottom", "top-left", "top-right", "bottom-left", "bottom-right", "maximize", "minimize"):
            argv = bridge.build_action("tile", layout)
            self.assertIsNotNone(argv, f"tile/{layout} should be allow-listed")
            self.assertEqual(argv[0], "busctl")
        for scale in ("100", "125", "150", "175", "200"):
            argv = bridge.build_action("display", scale)
            self.assertIsNotNone(argv, f"display/{scale} should be allow-listed")
            self.assertEqual(argv[0], "kscreen-doctor")

    def test_asir_files_explorer_and_calculator_app_complete(self) -> None:
        files_qml = (REPO_ROOT / "applications/asir-files/qml/Main.qml").read_text(encoding="utf-8")
        files_cpp = (REPO_ROOT / "applications/asir-files/src/main.cpp").read_text(encoding="utf-8")
        for feat in ("addTab", "gridView", "AsirSearchField", "AsirEmptyState", "files.favorites", "files.volumes", "archiveSelected"):
            self.assertIn(feat, files_qml)
        for backend_feat in ("QStorageInfo", "formatPermissions", "archiveSelected"):
            self.assertIn(backend_feat, files_cpp)

        calc_dir = REPO_ROOT / "applications/asir-calculator"
        self.assertTrue((calc_dir / "CMakeLists.txt").exists())
        self.assertTrue((calc_dir / "asir-calculator.desktop").exists())
        self.assertTrue((calc_dir / "src/main.cpp").exists())
        calc_qml = (calc_dir / "qml/Main.qml").read_text(encoding="utf-8")
        self.assertIn("import AsirDesign 1.0", calc_qml)
        self.assertIn("LayoutMirroring.enabled: AsirTheme.isRtl", calc_qml)


if __name__ == "__main__":
    unittest.main()
