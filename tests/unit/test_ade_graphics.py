"""ADE graphics capability detection: effects follow the real display path (Phase 4, ADR-0006)."""
from __future__ import annotations

import contextlib
import importlib.machinery
import importlib.util
import io
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REPO_ROOT = Path(__file__).resolve().parents[2]
BRIDGE = REPO_ROOT / "desktop/session/asiros-system"
SESSION = REPO_ROOT / "desktop/session/asiros-session"
QML = REPO_ROOT / "desktop/shell/qml/AsirSystem.qml"


def load_bridge():
    loader = importlib.machinery.SourceFileLoader("asiros_system", str(BRIDGE))
    spec = importlib.util.spec_from_loader("asiros_system", loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def make_nodes(base: Path, *names: str) -> str:
    base.mkdir(parents=True, exist_ok=True)
    for name in names:
        (base / name).touch()
    return str(base)


class GraphicsCapabilityTests(unittest.TestCase):
    def setUp(self) -> None:
        self.bridge = load_bridge()
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def capability(self, dri: tuple[str, ...], drm: tuple[str, ...], virt: str = "microsoft"):
        dri_dir = make_nodes(self.root / "dev-dri", *dri) if dri else str(self.root / "no-dri")
        drm_dir = make_nodes(self.root / "sys-drm", *drm) if drm else str(self.root / "no-drm")
        return self.bridge.graphics_capability(dri_dir=dri_dir, drm_dir=drm_dir, virt=virt)

    def test_render_node_means_full_gpu_path(self) -> None:
        cap = self.capability(("card0", "renderD128"), ("card0",), virt="none")
        self.assertEqual(cap["tier"], "full")
        self.assertFalse(cap["softwareRendering"])
        self.assertTrue(cap["renderNode"])

    def test_hyperv_kms_without_render_node_is_software(self) -> None:
        # Measured on the AsirOS Hyper-V VM: hyperv_drm exposes card1 and no renderD node.
        cap = self.capability(("by-path", "card1"), ("card1", "card1-Virtual-1"))
        self.assertEqual(cap["tier"], "software")
        self.assertTrue(cap["softwareRendering"])
        self.assertTrue(cap["drmCard"])
        self.assertFalse(cap["renderNode"])
        self.assertEqual(cap["virt"], "microsoft")

    def test_no_drm_device_is_minimal(self) -> None:
        cap = self.capability((), ())
        self.assertEqual(cap["tier"], "minimal")
        self.assertTrue(cap["softwareRendering"])

    def test_connector_entries_are_not_mistaken_for_cards(self) -> None:
        cap = self.capability((), ("card1-Virtual-1", "version"))
        self.assertEqual(cap["tier"], "minimal")

    def test_env_for_full_path_only_sets_tier(self) -> None:
        cap = self.capability(("renderD128",), ("card0",), virt="none")
        self.assertEqual(self.bridge.graphics_env_lines(cap), ["ASIROS_GRAPHICS_TIER=full"])

    def test_env_for_software_path_selects_qt_software_backend(self) -> None:
        cap = self.capability(("card1",), ("card1",))
        self.assertEqual(
            self.bridge.graphics_env_lines(cap),
            ["ASIROS_GRAPHICS_TIER=software", "QT_QUICK_BACKEND=software", "ASIROS_LOW_RESOURCE=1"],
        )

    def test_graphics_env_subcommand_prints_assignments(self) -> None:
        cap = {"tier": "software", "softwareRendering": True}
        out = io.StringIO()
        with mock.patch.object(self.bridge, "graphics_capability", return_value=cap):
            with contextlib.redirect_stdout(out):
                rc = self.bridge.main(["asiros-system", "graphics-env"])
        self.assertEqual(rc, 0)
        self.assertIn("QT_QUICK_BACKEND=software", out.getvalue().splitlines())

    def test_virtualization_failure_reports_unknown(self) -> None:
        self.bridge.virtualization.cache_clear()
        with mock.patch.object(self.bridge.subprocess, "run", side_effect=OSError("missing")):
            self.assertEqual(self.bridge.virtualization(), "unknown")
        self.bridge.virtualization.cache_clear()


class GraphicsWiringTests(unittest.TestCase):
    def test_session_evaluates_graphics_env_before_exec(self) -> None:
        text = SESSION.read_text(encoding="utf-8")
        eval_at = text.index("asiros-system graphics-env")
        self.assertLess(eval_at, text.index("exec /usr/bin/kwin_wayland"))
        self.assertIn("|| true", text[eval_at - 80:eval_at + 80])

    def test_bridge_snapshot_publishes_graphics_section(self) -> None:
        self.assertIn('"graphics": graphics_capability()', BRIDGE.read_text(encoding="utf-8"))

    def test_shell_exposes_graphics_tier_to_qml(self) -> None:
        text = QML.read_text(encoding="utf-8")
        self.assertIn('section("graphics")', text)
        self.assertIn("readonly property string graphicsTier", text)
        self.assertIn("readonly property bool lowResource", text)

    def test_desktop_shell_applies_low_resource_and_notifications(self) -> None:
        desktop = (REPO_ROOT / "desktop/shell/qml/AsirDesktop.qml").read_text(encoding="utf-8")
        self.assertIn("ubuntu.lowResource", desktop)
        self.assertIn("AsirTheme.blurEnabled = false", desktop)
        self.assertIn("AsirTheme.reducedMotion = true", desktop)
        self.assertIn("AsirTheme.applyScheduledTheme(", desktop)
        self.assertIn("notificationsOpen", desktop)

        topbar = (REPO_ROOT / "desktop/shell/qml/AsirTopBar.qml").read_text(encoding="utf-8")
        self.assertIn('togglePopup("notifications")', topbar)

        popups = (REPO_ROOT / "desktop/shell/qml/AsirPopups.qml").read_text(encoding="utf-8")
        self.assertIn("AsirNotifications", popups)
        self.assertIn("shell.notificationsOpen", popups)


if __name__ == "__main__":
    unittest.main()
