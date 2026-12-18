"""Milestone 5 (native Qt6 apps) & Milestone 7 (modular asiros-* Debian packages)."""
from __future__ import annotations

import json
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]


class NativeAppsTests(unittest.TestCase):
    def test_native_apps_manifest_and_sources(self) -> None:
        manifest = json.loads((REPO_ROOT / "applications/manifests/native-apps.json").read_text(encoding="utf-8"))
        by_id = {app["id"]: app for app in manifest["applications"]}
        for app_id in ("asir-welcome", "asir-files", "asir-terminal", "asir-settings", "asir-store",
                          "asir-monitor", "asir-security", "asir-update", "asir-connect", "asir-disks",
                          "asir-backup", "asir-editor", "asir-diagnostics", "asir-screenshot", "asir-top"):
            self.assertEqual(by_id[app_id]["status"], "implemented")
            app_dir = REPO_ROOT / "applications" / app_id
            for rel in ("CMakeLists.txt", "src/main.cpp", "qml/Main.qml", f"{app_id}.desktop"):
                self.assertTrue((app_dir / rel).is_file(), f"Missing {app_id}/{rel}")
            cpp = (app_dir / "src/main.cpp").read_text(encoding="utf-8")
            qml = (app_dir / "qml/Main.qml").read_text(encoding="utf-8")
            self.assertIn("import AsirDesign 1.0", qml)
            self.assertIn("LayoutMirroring.enabled: AsirTheme.isRtl", qml)

    def test_desktop_ships_standard_community_apps(self) -> None:
        pkgs = (REPO_ROOT / "base/packages/desktop-ade.list").read_text(encoding="utf-8")
        for pkg in ("dolphin", "konsole", "kate", "spectacle", "okular", "gwenview", "ark",
                    "epiphany-browser", "plasma-discover", "htop", "plasma-systemmonitor", "partitionmanager"):
            self.assertIn(pkg, pkgs)
        dock = (REPO_ROOT / "desktop/shell/qml/AsirDock.qml").read_text(encoding="utf-8")
        self.assertIn("org.kde.dolphin.desktop", dock)
        self.assertIn("org.kde.discover.desktop", dock)
        self.assertIn("org.kde.kate.desktop", dock)
        self.assertIn("org.kde.plasma-systemmonitor.desktop", dock)


class ModularPackagesTests(unittest.TestCase):
    def test_modular_ade_debian_packages_exist(self) -> None:
        for pkg in ("asiros-design-system", "asiros-session", "asiros-shell", "asiros-desktop"):
            pkg_dir = REPO_ROOT / "packages" / pkg / "debian"
            for f in ("control", "changelog", "copyright", "rules"):
                self.assertTrue((pkg_dir / f).is_file(), f"Missing packages/{pkg}/debian/{f}")
        meta_ctrl = (REPO_ROOT / "packages/asiros-desktop/debian/control").read_text(encoding="utf-8")
        for dep in ("asir-base", "asir-branding", "asiros-design-system", "asiros-session", "asiros-shell"):
            self.assertIn(dep, meta_ctrl)

    def test_build_packages_stages_modular_ade_debs(self) -> None:
        script = (REPO_ROOT / "scripts/build-packages.sh").read_text(encoding="utf-8")
        for pkg in ("asiros-design-system", "asiros-session", "asiros-shell", "asiros-desktop"):
            self.assertIn(pkg, script)

    def test_ade_component_and_asset_packages_exist(self) -> None:
        for pkg in (
            "asiros-wallpapers", "asiros-icons", "asiros-themes",
            "asiros-settings", "asiros-files", "asiros-terminal",
            "asiros-store", "asiros-monitor", "asiros-security",
            "asiros-notifications", "asiros-launcher", "asiros-control-center",
        ):
            pkg_dir = REPO_ROOT / "packages" / pkg / "debian"
            for f in ("control", "changelog", "copyright", "rules"):
                self.assertTrue((pkg_dir / f).is_file(), f"Missing packages/{pkg}/debian/{f}")


if __name__ == "__main__":
    unittest.main()
