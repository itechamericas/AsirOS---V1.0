"""Unit tests for AsirOS ADE standalone distribution, OS/data preservation, and packaging."""
from __future__ import annotations

import hashlib
import importlib.machinery
import importlib.util
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REPO_ROOT = Path(__file__).resolve().parents[2]


def load_script_module(rel_path: str, name: str):
    path = REPO_ROOT / rel_path
    loader = importlib.machinery.SourceFileLoader(name, str(path))
    spec = importlib.util.spec_from_loader(name, loader)
    assert spec is not None
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


class DistributionScriptsAndDocsTests(unittest.TestCase):
    def test_required_distribution_files_exist(self) -> None:
        for rel in (
            "install.sh",
            "update.sh",
            "uninstall.sh",
            "INSTALL.md",
            "COMPATIBILITY.md",
            "SECURITY.md",
            "CHANGELOG.md",
            "README.md",
            ".github/workflows/ci.yml",
            ".github/workflows/release-ade.yml",
            "tests/integration/test_ade_install_preservation.sh",
        ):
            self.assertTrue((REPO_ROOT / rel).is_file(), f"Missing required distribution file: {rel}")

    def test_installer_flags_security_and_manifest(self) -> None:
        install = (REPO_ROOT / "install.sh").read_text(encoding="utf-8")
        for flag in (
            "--help",
            "--check",
            "--dry-run",
            "--profile",
            "--channel",
            "--no-reboot",
            "--keep-display-manager",
            "--local-debs",
            "--apt-repo",
            "--keyring",
            "--from-source",
            "--release-only",
            "--source-ref",
            "--update",
        ):
            self.assertIn(flag, install, f"install.sh missing required flag: {flag}")
        for required_token in (
            "https://github.com/itechamericas/AsirOS---V1.0",
            "--proto '=https' --tlsv1.2",
            "sha256sum --strict -c",
            "gpgv --keyring",
            'MANIFEST_DIR="/var/lib/asiros-ade"',
            "install-manifest.json",
            "/usr/share/wayland-sessions/asiros-ade.desktop",
            "resolute",
            "noble",
            "trixie",
            "linuxmint",
            "zorin",
        ):
            self.assertIn(required_token, install)
        code = "\n".join(ln for ln in install.splitlines() if not ln.lstrip().startswith("#"))
        for forbidden in ("[" + "trusted=yes]", "--allow-unauthenticated", "dist-upgrade", "useradd"):
            self.assertNotIn(forbidden, code, f"Forbidden pattern in install.sh: {forbidden}")

    def test_installer_falls_back_to_source_and_reports_http_status(self) -> None:
        install = (REPO_ROOT / "install.sh").read_text(encoding="utf-8")
        probe = install.split("probe_url() {", 1)[1].split("\n}\n", 1)[0]
        # curl -f with "|| printf 000" printed "404000"; the probe must not use -f.
        self.assertNotIn("-fsSL", probe)
        self.assertIn('code="000"', probe)
        # The package source is resolved before the confirmation prompt.
        self.assertLess(install.index("\nresolve_package_source\n"), install.index('confirm_action "Proceed with installing'))
        self.assertIn('build_from_source "${WORK_DIR}"', install)
        self.assertIn("build-essential", install)
        self.assertIn('apt-mark auto "${missing[@]}"', install)
        self.assertIn('/archive/${SOURCE_REF}.tar.gz', install)

    def test_installer_makes_no_changes_on_asiros(self) -> None:
        install = (REPO_ROOT / "install.sh").read_text(encoding="utf-8")
        guard = install.index('if [[ "${OS_ID}" == "asiros" ]]; then')
        self.assertLess(guard, install.index("\nresolve_package_source\n"))
        self.assertIn("ADE is already part of", install)

    def test_installer_update_only_reinstalls_installed_ade_packages(self) -> None:
        install = (REPO_ROOT / "install.sh").read_text(encoding="utf-8")
        body = install[install.index("run_update() {"):install.index("\n}\n", install.index("run_update() {"))]
        # Same-version development builds must still replace the installed files.
        self.assertIn("--reinstall", body)
        self.assertIn("is_installed", body)
        for untouched in ("write_manifest", "systemctl set-default", "sddm"):
            self.assertNotIn(untouched, body)
        # --update runs before the AsirOS guard, so AsirOS itself can be updated.
        self.assertLess(install.index("\n    run_update\n"),
                        install.index('if [[ "${OS_ID}" == "asiros" ]]; then'))

    def test_asiros_update_refreshes_every_non_live_ade_file(self) -> None:
        """refresh-ade-files.sh (install.sh --update on AsirOS) must keep up with build-rootfs.sh."""
        import re
        rootfs = (REPO_ROOT / "scripts/build-rootfs.sh").read_text(encoding="utf-8")
        section = rootfs[rootfs.index("# Phase 4 desktop profile: install ADE"):]
        section = section[:section.index("\n# 7. ")]
        refresh = (REPO_ROOT / "scripts/refresh-ade-files.sh").read_text(encoding="utf-8")
        live_only = (
            "49-asiros-live-packagekit.rules",   # live user may install apps without a password
            "/etc/xdg/kscreenlockerrc",          # no screen lock for the live account
            "/home/",                            # live account's shortcuts
            "asiros-install.desktop",            # "Install AsirOS" launcher
            "20-asiros-live-autologin.conf",     # live autologin
            "/tmp/",                             # native build scratch directory
        )
        dests = set()
        for line in section.splitlines():
            if re.match(r"\s*(install -D|cp -a)", line) or line.strip().startswith('"${ROOTFS}'):
                dests.update(re.findall(r'\$\{ROOTFS\}(/[^"\s]+)', line))
        dests = {d for d in dests if not any(x in d for x in live_only)}
        self.assertGreater(len(dests), 15)
        for dest in sorted(dests):
            self.assertTrue(dest.rstrip("/") in refresh, f"refresh-ade-files.sh does not refresh {dest}")
        for x in live_only[:-1]:
            self.assertNotIn(x, refresh.split("set -euo pipefail", 1)[1])
        # The shell is compiled exactly as the image does and installed by the refresh script.
        self.assertIn("-DCMAKE_INSTALL_PREFIX=/usr", rootfs)
        install = (REPO_ROOT / "install.sh").read_text(encoding="utf-8")
        self.assertIn("-DCMAKE_INSTALL_PREFIX=/usr", install)
        self.assertIn("refresh-ade-files.sh", install)

    def test_shell_qml_cache_is_keyed_on_installed_qml(self) -> None:
        launcher = (REPO_ROOT / "desktop/session/asiros-shell").read_text(encoding="utf-8")
        self.assertIn("QML_DISK_CACHE_PATH", launcher)
        self.assertLess(launcher.index("QML_DISK_CACHE_PATH"), launcher.index('"${SHELL_BIN}" /usr/share'))

    def test_uninstaller_preserves_users_and_avoids_autoremove(self) -> None:
        uninstall = (REPO_ROOT / "uninstall.sh").read_text(encoding="utf-8")
        for flag in ("--help", "--dry-run", "--purge-config"):
            self.assertIn(flag, uninstall)
        self.assertIn("/var/lib/asiros-ade/install-manifest.json", uninstall)
        code_lines = [
            ln for ln in uninstall.splitlines()
            if not ln.lstrip().startswith("#") and "PRESERVED" not in ln
        ]
        code = "\n".join(code_lines)
        self.assertNotIn("autoremove", code)
        self.assertNotIn("userdel", code)

    def test_updater_upgrades_only_ade_packages(self) -> None:
        update = (REPO_ROOT / "update.sh").read_text(encoding="utf-8")
        for flag in ("--help", "--check", "--dry-run", "--channel"):
            self.assertIn(flag, update)
        self.assertIn("--only-upgrade", update)
        self.assertIn("asiros-config-migrate", update)

    def test_docs_reference_verified_default_branch_main(self) -> None:
        for doc in ("README.md", "INSTALL.md"):
            text = (REPO_ROOT / doc).read_text(encoding="utf-8")
            self.assertIn(
                "https://raw.githubusercontent.com/itechamericas/AsirOS---V1.0/main/install.sh",
                text,
            )


class StandaloneAdePackagesTests(unittest.TestCase):
    STANDALONE_PKGS = (
        "asiros-ade-core",
        "asiros-ade",
        "asiros-ade-full",
        "asiros-compositor",
        "asiros-dock",
        "asiros-control-hub",
        "asiros-workspaces",
        "asiros-connect",
        "asiros-design-system",
        "asiros-session",
        "asiros-shell",
        "asiros-shell-native",
        "asiros-themes",
        "asiros-icons",
        "asiros-wallpapers",
    )

    def test_standalone_ade_packages_complete_and_os_preserving(self) -> None:
        for pkg in self.STANDALONE_PKGS:
            deb_dir = REPO_ROOT / "packages" / pkg / "debian"
            for req in ("control", "changelog", "copyright", "rules"):
                self.assertTrue((deb_dir / req).is_file(), f"Missing packages/{pkg}/debian/{req}")
            ctrl = (deb_dir / "control").read_text(encoding="utf-8")
            self.assertNotIn("asir-base", ctrl, f"Standalone ADE package {pkg} must not depend on asir-base")
            self.assertNotIn("asir-branding", ctrl, f"Standalone ADE package {pkg} must not depend on asir-branding")
            inst_file = deb_dir / "install"
            if inst_file.is_file():
                inst = inst_file.read_text(encoding="utf-8")
                self.assertNotIn("etc/os-release", inst)
                self.assertNotIn("etc/xdg/kwin", inst)

    def test_standalone_shell_has_its_runtime_and_compiled_shell(self) -> None:
        # On Debian 13 the session stopped at "Qt 6 QML runtime (qml) not found" and
        # asiros-shell-bin was never packaged; the session ended in a black screen.
        shell = (REPO_ROOT / "packages/asiros-shell/debian/control").read_text(encoding="utf-8")
        for dep in ("qml-qt6", "qt6-wayland", "qml6-module-qtquick-effects", "qml6-module-qtcore",
                    "qml6-module-qt-labs-folderlistmodel", "qt6-svg-plugins"):
            self.assertIn(dep, shell)
        self.assertIn("Recommends: asiros-shell-native", shell)
        native = (REPO_ROOT / "packages/asiros-shell-native/debian/control").read_text(encoding="utf-8")
        for dep in ("qt6-base-dev (>= 6.8)", "libkf6windowsystem-dev", "qml6-module-org-kde-layershell",
                    "layer-shell-qt", "plasma-workspace", "${shlibs:Depends}"):
            self.assertIn(dep, native)
        self.assertIn("-DCMAKE_INSTALL_LIBEXECDIR=libexec",
                      (REPO_ROOT / "packages/asiros-shell-native/debian/rules").read_text(encoding="utf-8"))
        session = (REPO_ROOT / "packages/asiros-session/debian/control").read_text(encoding="utf-8")
        for dep in ("libkscreen-bin", "kwin-style-breeze | breeze", "breeze-cursor-theme"):
            self.assertIn(dep, session)
        build = (REPO_ROOT / "scripts/build-packages.sh").read_text(encoding="utf-8")
        self.assertIn('BUILT_PATTERNS+=("asiros-shell-native")', build)

    def test_build_repo_publishes_both_asir_and_asiros_packages(self) -> None:
        repo_script = (REPO_ROOT / "scripts/build-repo.sh").read_text(encoding="utf-8")
        self.assertIn("asir-*.deb", repo_script)
        self.assertIn("asiros-*.deb", repo_script)
        self.assertIn("--codename", repo_script)

    def test_build_packages_supports_ade_only_and_standalone_metapackages(self) -> None:
        script = (REPO_ROOT / "scripts/build-packages.sh").read_text(encoding="utf-8")
        for token in ("--ade-only", "asiros-ade-core", "asiros-ade", "asiros-ade-full", "asiros-compositor"):
            self.assertIn(token, script)


class UserDataAndSystemPreservationTests(unittest.TestCase):
    def test_config_migrate_preserves_personal_files_and_existing_prefs(self) -> None:
        mod = load_script_module("desktop/session/asiros-config-migrate", "asiros_config_migrate")
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "custom_home_john"
            home.mkdir()
            (home / "Documents").mkdir()
            doc = home / "Documents" / "tax-report.txt"
            doc.write_text("confidential personal data\n", encoding="utf-8")
            ssh_dir = home / ".ssh"
            ssh_dir.mkdir()
            ssh_key = ssh_dir / "id_ed25519"
            ssh_key.write_text("DUMMY-TEST-KEY-MATERIAL\n", encoding="utf-8")
            kde_cfg = home / ".config" / "kdeglobals"
            kde_cfg.parent.mkdir(parents=True)
            kde_cfg.write_text("[General]\nColorScheme=BreezeDark\n", encoding="utf-8")

            before_hashes = {
                p: hashlib.sha256(p.read_bytes()).hexdigest()
                for p in (doc, ssh_key, kde_cfg)
            }

            custom_xdg_cfg = home / ".custom-xdg-config"
            env = {
                "HOME": str(home),
                "XDG_CONFIG_HOME": str(custom_xdg_cfg),
                "XDG_DATA_HOME": str(home / ".custom-xdg-data"),
                "XDG_CACHE_HOME": str(home / ".custom-xdg-cache"),
                "XDG_STATE_HOME": str(home / ".custom-xdg-state"),
            }
            with mock.patch.dict(os.environ, env, clear=False), mock.patch.object(Path, "home", return_value=home):
                conf = mod.migrate_user_config()
                self.assertEqual(conf, custom_xdg_cfg / "asiros" / "ade.conf")
                self.assertTrue(conf.is_file())
                self.assertEqual((custom_xdg_cfg / "asiros" / "schema-version").read_text(encoding="utf-8").strip(), "1")

                # Customize preferences and re-run migration (simulating an ADE update): must NEVER reset!
                conf.write_text("[Appearance]\nthemeId=emerald\ndockSize=72\n", encoding="utf-8")
                mod.migrate_user_config()
                self.assertIn("themeId=emerald", conf.read_text(encoding="utf-8"))
                self.assertIn("dockSize=72", conf.read_text(encoding="utf-8"))

            for p, expected in before_hashes.items():
                self.assertEqual(hashlib.sha256(p.read_bytes()).hexdigest(), expected)

    def test_config_migrate_copies_legacy_config_non_destructively(self) -> None:
        mod = load_script_module("desktop/session/asiros-config-migrate", "asiros_config_migrate_legacy")
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "alice"
            legacy = home / ".config" / "AsirOS" / "asiros-shell.conf"
            legacy.parent.mkdir(parents=True)
            legacy.write_text("[Appearance]\ndarkMode=false\n", encoding="utf-8")
            env = {"HOME": str(home), "XDG_CONFIG_HOME": str(home / ".config")}
            with mock.patch.dict(os.environ, env, clear=False), mock.patch.object(Path, "home", return_value=home):
                conf = mod.migrate_user_config()
                self.assertIn("darkMode=false", conf.read_text(encoding="utf-8"))
                self.assertTrue(legacy.is_file(), "Legacy file must remain untouched")

    def test_session_scopes_xdg_and_desktop_persists_xdg_settings(self) -> None:
        session = (REPO_ROOT / "desktop/session/asiros-session").read_text(encoding="utf-8")
        self.assertIn('XDG_CONFIG_DIRS="/usr/share/asiros/xdg:', session)
        self.assertIn("/usr/libexec/asiros-config-migrate", session)

        desktop = (REPO_ROOT / "desktop/shell/qml/AsirDesktop.qml").read_text(encoding="utf-8")
        self.assertIn('"/asiros/ade.conf"', desktop)
        for prop in ("themeId", "dockFloating", "dockSize", "dockMagnify"):
            self.assertIn(prop, desktop)

    def test_system_bridge_systemd_networkd_fallback_and_standalone_os_info(self) -> None:
        mod = load_script_module("desktop/session/asiros-system", "asiros_system_dist")

        def fake_run(*cmd, timeout=3):
            if cmd[0] == "nmcli":
                return None
            if cmd == ("systemctl", "is-active", "systemd-networkd.service"):
                return "active"
            if cmd == ("ip", "-j", "addr", "show"):
                return '[{"ifname":"lo","operstate":"UNKNOWN","addr_info":[]},{"ifname":"ens3","operstate":"UP","address":"52:54:00:12:34:56","addr_info":[{"family":"inet","local":"10.0.2.15","prefixlen":24}]}]'
            return None

        with mock.patch.object(mod, "run", side_effect=fake_run):
            net = mod.network()
        self.assertTrue(net["ok"])
        self.assertEqual(net["backend"], "systemd-networkd")
        self.assertFalse(net["mutable"])
        self.assertEqual(net["connection"], "ens3")
        self.assertEqual(net["interfaces"][0]["ip4"], "10.0.2.15/24")

        fake_os = 'PRETTY_NAME="Ubuntu 26.04 LTS"\nID=ubuntu\nVERSION_CODENAME=resolute\n'
        fake_uname = mock.Mock(release="6.14.0-generic", nodename="workstation")
        with mock.patch.object(mod, "read", side_effect=lambda p: fake_os if p == "/etc/os-release" else "120.5 0.0"), \
             mock.patch.object(mod, "is_live", return_value=False), \
             mock.patch.object(mod.os, "uname", return_value=fake_uname, create=True):
            info = mod.os_info()
        self.assertEqual(info["id"], "ubuntu")
        self.assertEqual(info["name"], "Ubuntu 26.04 LTS")
        self.assertTrue(info["standalone_ade"])


if __name__ == "__main__":
    unittest.main()
