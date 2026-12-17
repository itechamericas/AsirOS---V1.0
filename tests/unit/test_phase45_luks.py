"""Phase 3.5 LUKS2, Phase 4 desktop runtime checks, and Phase 5 theme/notifications tests."""
from __future__ import annotations

import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]


def read(rel: str) -> str:
    return (REPO_ROOT / rel).read_text(encoding="utf-8")


class Phase45LuksTests(unittest.TestCase):
    def test_phase35_luks2_partition_and_passphrase_stack(self) -> None:
        part = read("installer/calamares/modules/partition.conf")
        self.assertIn("luksGeneration: luks2", part)
        self.assertIn("enableLuksAutomatedPartitioning: true", part)
        self.assertIn("noEncrypt: true", part)
        self.assertIn('mountPoint: "/boot"', part)
        target_pkgs = read("base/packages/installer-target.list")
        self.assertIn("cryptsetup-initramfs", target_pkgs)
        self.assertIn("plymouth-label", read("base/packages/desktop-ade.list"))

    def test_phase4_desktop_runtime_checks_exist_and_wired(self) -> None:
        guest = read("tests/smoke/guest-desktop-checks.sh")
        for needle in ("sddm.service", "kwin_wayland", "Xwayland", "pipewire", "QT_ENABLE_HIGHDPI_SCALING", "kwinrulesrc"):
            self.assertIn(needle, guest)
        runner = read("tests/smoke/desktop-runtime-checks.py")
        self.assertIn("guest-desktop-checks.sh", runner)
        self.assertIn("ASIROS_DESKTOP_RESULT", runner)
        self.assertIn("desktop-checks:", read("Makefile"))

    def test_phase5_theme_schedule_and_notification_center(self) -> None:
        theme = read("desktop/design-system/qml/AsirDesign/AsirTheme.qml")
        self.assertIn("property bool autoThemeSchedule: false", theme)
        self.assertIn("function applyScheduledTheme(hour)", theme)
        self.assertIn("property bool reducedMotion: false", theme)

        notif = read("desktop/shell/qml/AsirNotifications.qml")
        self.assertIn("LayoutMirroring.enabled: AsirTheme.isRtl", notif)
        self.assertIn("AsirTheme.reducedMotion", notif)
        self.assertIn("AsirTheme.autoThemeSchedule", notif)
        self.assertIn("Accessible.name:", notif)


if __name__ == "__main__":
    unittest.main()
