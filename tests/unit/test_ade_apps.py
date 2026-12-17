"""ADE terminal, App Store, application launcher and boot splash (Phase 4)."""
from __future__ import annotations

import re
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]


def read(rel: str) -> str:
    return (REPO_ROOT / rel).read_text(encoding="utf-8")


def pkgs(rel: str) -> set[str]:
    return {l.strip() for l in read(rel).splitlines() if l.strip() and not l.lstrip().startswith("#")}


class AdeAppsTests(unittest.TestCase):
    def test_desktop_ships_terminal_store_and_polkit_agent(self) -> None:
        desktop = pkgs("base/packages/desktop-ade.list")
        for pkg in ("konsole", "plasma-discover", "packagekit", "polkit-kde-agent-1",
                    "libglib2.0-bin", "qml6-module-qt-labs-folderlistmodel", "plymouth-label"):
            with self.subTest(pkg=pkg):
                self.assertIn(pkg, desktop)
        # docs/PACKAGE_COMPATIBILITY.md: Snap is optional, never installed by default.
        self.assertFalse({"snapd", "plasma-discover-backend-snap"} & desktop)

    def test_launcher_accepts_only_desktop_ids(self) -> None:
        script = read("desktop/session/asiros-launch")
        self.assertIn('=~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]', script)
        self.assertIn('exec gio launch "${entry}"', script)
        self.assertNotIn("eval", script)
        handler = read("desktop/session/asiros-launch.desktop")
        self.assertIn("MimeType=x-scheme-handler/asiros-launch;", handler)
        self.assertIn("NoDisplay=true", handler)
        self.assertIn("x-scheme-handler/asiros-launch=asiros-launch.desktop", read("desktop/session/ade-mimeapps.list"))

    def test_shell_launches_terminal_and_store(self) -> None:
        shell = read("desktop/shell/qml/ShellRoot.qml")
        self.assertIn('Qt.openUrlExternally("asiros-launch:" + appId)', shell)
        # Terminal is Grok's built-in PTY terminal (real bash); Konsole stays in All Applications.
        self.assertIn("shellWindow.toggleTerminal()", shell)
        self.assertIn("konsole", pkgs("base/packages/desktop-ade.list"))
        self.assertIn('app: "org.kde.discover"', shell)
        self.assertIn("AsirAppGrid {", shell)
        self.assertIn('QML_XHR_ALLOW_FILE_READ="1"', read("desktop/session/asiros-shell"))
        self.assertIn("polkit-kde-authentication-agent-1", read("desktop/session/asiros-shell"))

    def test_live_packagekit_rule_is_scoped_and_removed_on_install(self) -> None:
        rule = read("security/polkit/49-asiros-live-packagekit.rules")
        live_user = re.search(r'^ASIROS_LIVE_USER="([^"]+)"', read("base/config/asir-release.env"), re.M).group(1)
        self.assertIn(f'subject.user === "{live_user}"', rule)
        self.assertIn('action.id.indexOf("org.freedesktop.packagekit.") === 0', rule)
        self.assertIn("subject.local && subject.active", rule)
        self.assertIn("49-asiros-live-packagekit.rules", read("installer/scripts/asiros-installer-target-setup"))

    def test_boot_splash_uses_the_asiros_logo(self) -> None:
        theme = read("boot/plymouth/asiros/asiros.plymouth")
        self.assertIn("ModuleName=two-step", theme)
        self.assertIn("ImageDir=/usr/share/plymouth/themes/asiros", theme)
        build = read("scripts/build-rootfs.sh")
        self.assertIn('-o "${PLY_THEME}/watermark.png" "${REPO_ROOT}/branding/logos/asiros-logo-dark.svg"', build)
        self.assertIn("update-alternatives --set default.plymouth /usr/share/plymouth/themes/asiros/asiros.plymouth", build)
        self.assertIn('"splash"', read("installer/calamares/modules/grubcfg.conf"))

    def test_ade_shell_stays_behind_application_windows(self) -> None:
        shell = read("desktop/shell/qml/ShellRoot.qml")
        self.assertNotIn("visibility: Window.FullScreen", shell)
        self.assertIn("visibility: Window.Maximized", shell)
        self.assertIn("Qt.WindowStaysOnBottomHint", shell)
        title_match = re.search(r'title:\s*"([^"]+)"', shell)
        self.assertIsNotNone(title_match)
        shell_title = title_match.group(1)

        rules = read("desktop/compositor/kwinrulesrc.asiros")
        self.assertIn(f"title={shell_title}", rules)
        self.assertIn("titlematch=1", rules)
        self.assertIn("below=true", rules)
        self.assertIn("belowrule=2", rules)
        self.assertIn("fullscreen=false", rules)
        self.assertIn("fullscreenrule=2", rules)

        build = read("scripts/build-rootfs.sh")
        self.assertIn(
            'install -Dm0644 "${REPO_ROOT}/desktop/compositor/kwinrulesrc.asiros" "${ROOTFS}/etc/xdg/kwinrulesrc"',
            build,
        )

    def test_everyday_desktop_apps_and_mime_defaults(self) -> None:
        ade_pkgs = pkgs("base/packages/desktop-ade.list")
        for pkg in ("falkon", "kate", "kde-spectacle", "okular", "gwenview", "ark"):
            self.assertIn(pkg, ade_pkgs)
        # falkon's postinst needs /usr/share/qt5 to exist before apt-get install runs.
        build = read("scripts/build-rootfs.sh")
        qt5 = build.index('install -d -m0755 "${ROOTFS}/usr/share/qt5"')
        self.assertLess(qt5, build.index("apt-get install -y --no-install-recommends \"${PKGS[@]}\""))
        mime = read("desktop/session/ade-mimeapps.list")
        for expected in (
            "inode/directory=org.kde.dolphin.desktop",
            "x-scheme-handler/https=org.kde.falkon.desktop",
            "text/plain=org.kde.kate.desktop",
            "application/pdf=org.kde.okular.desktop",
            "image/png=org.kde.gwenview.desktop",
            "application/zip=org.kde.ark.desktop",
        ):
            self.assertIn(expected, mime)
        self.assertIn('app: "org.kde.falkon"', read("desktop/shell/qml/ShellRoot.qml"))


if __name__ == "__main__":
    unittest.main()
