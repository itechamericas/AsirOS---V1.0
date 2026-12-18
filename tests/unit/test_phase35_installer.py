"""Unit tests for the AsirOS 1.0 Phase 3.5 graphical installer (Calamares) configuration.

These check the installer's static configuration for the Phase 3.5 security rules:
zero hardcoded credentials, no live-session access left on installed systems, and a
GRUB menu that keeps the automated tests' entry in place. They do not replace the
QEMU install test (tests/smoke/qemu-install-test.py), which exercises a real install.
"""

from __future__ import annotations

import re
import unittest
from pathlib import Path

try:
    import yaml  # PyYAML ships with the system Python on Ubuntu and GitHub's ubuntu runners.
except ImportError:  # pragma: no cover - environment dependent
    yaml = None

REPO_ROOT = Path(__file__).resolve().parents[2]
CAL = REPO_ROOT / "installer/calamares"
MODULES = CAL / "modules"
TARGET_SETUP = REPO_ROOT / "installer/scripts/asiros-installer-target-setup"

# Calamares modules that need a configuration file in /etc/calamares/modules.
MODULES_NEEDING_CONFIG = {
    "welcome", "locale", "keyboard", "partition", "users", "unpackfs", "mount",
    "machineid", "fstab", "removeuser", "grubcfg", "bootloader", "finished",
}


def _release_env() -> dict[str, str]:
    env = {}
    for line in (REPO_ROOT / "base/config/asir-release.env").read_text(encoding="utf-8").splitlines():
        m = re.match(r'^([A-Z_]+)="([^"$]*)"$', line.strip())
        if m:
            env[m.group(1)] = m.group(2)
    return env


def _load(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8"))


@unittest.skipIf(yaml is None, "PyYAML not installed")
class CalamaresConfigTests(unittest.TestCase):
    def test_all_configs_parse(self) -> None:
        for path in [CAL / "settings.conf", CAL / "branding/asiros/branding.desc", *MODULES.glob("*.conf")]:
            with self.subTest(path=path.name):
                self.assertIsInstance(_load(path), dict)

    def test_sequence_modules_have_configs(self) -> None:
        settings = _load(CAL / "settings.conf")
        instances = {f"{i['module']}@{i['id']}": i["config"] for i in settings.get("instances", [])}
        names = [m for step in settings["sequence"] for mods in step.values() for m in mods]
        for name in names:
            with self.subTest(module=name):
                if name in instances:
                    self.assertTrue((MODULES / instances[name]).is_file(), instances[name])
                elif name in MODULES_NEEDING_CONFIG:
                    self.assertTrue((MODULES / f"{name}.conf").is_file(), f"{name}.conf")

    def test_exec_order_removes_live_session_before_bootloader(self) -> None:
        settings = _load(CAL / "settings.conf")
        exec_steps = [m for step in settings["sequence"] for k, mods in step.items() if k == "exec" for m in mods]
        order = {name: i for i, name in enumerate(exec_steps)}
        # The live account goes first, so the first real account gets uid 1000.
        self.assertLess(order["unpackfs"], order["removeuser"])
        self.assertLess(order["removeuser"], order["users"])
        self.assertLess(order["initramfscfg"], order["shellprocess@target-setup"])
        self.assertLess(order["shellprocess@target-setup"], order["grubcfg"])
        self.assertLess(order["grubcfg"], order["bootloader"])
        self.assertEqual(exec_steps[-1], "umount")

    def test_users_no_hardcoded_credentials_and_root_locked(self) -> None:
        users = _load(MODULES / "users.conf")
        live_user = _release_env()["ASIROS_LIVE_USER"]
        self.assertFalse(users["setRootPassword"])
        self.assertFalse(users["doAutologin"])
        self.assertFalse(users["allowWeakPasswords"])
        self.assertNotIn("sudoersGroup", users, "Ubuntu's /etc/sudoers already covers %sudo")
        self.assertIn(live_user, users["user"]["forbidden_names"])
        groups = {g["name"] if isinstance(g, dict) else g for g in users["defaultGroups"]}
        self.assertIn("sudo", groups)
        for key in ("value",):
            for preset in (users.get("presets") or {}).values():
                self.assertNotIn(key, preset)

    def test_password_policy_matches_pam(self) -> None:
        users = _load(MODULES / "users.conf")
        pam = {}
        for line in (REPO_ROOT / "security/pam/asiros-pwquality.conf").read_text(encoding="utf-8").splitlines():
            m = re.match(r"^\s*(\w+)\s*=\s*(\S+)", line)
            if m:
                pam[m.group(1)] = m.group(2)
        cal = dict(item.split("=", 1) for item in users["passwordRequirements"]["libpwquality"])
        for key in ("minlen", "minclass", "maxrepeat", "maxsequence", "dictcheck", "usercheck"):
            with self.subTest(key=key):
                self.assertEqual(cal.get(key), pam.get(key))
        self.assertGreaterEqual(users["passwordRequirements"]["minLength"], int(pam["minlen"]))

    def test_removeuser_matches_live_user(self) -> None:
        live_user = _release_env()["ASIROS_LIVE_USER"]
        self.assertEqual(_load(MODULES / "removeuser.conf")["username"], live_user)
        self.assertIn(f'LIVE_USER="{live_user}"', TARGET_SETUP.read_text(encoding="utf-8"))

    def test_partitioning_never_preselects_erase_and_uses_luks2(self) -> None:
        part = _load(MODULES / "partition.conf")
        self.assertEqual(part["initialPartitioningChoice"], "none")
        self.assertEqual(part["luksGeneration"], "luks2")
        boot = [p for p in part["partitionLayout"] if p.get("mountPoint") == "/boot"]
        self.assertEqual(len(boot), 1, "GRUB cannot unlock Argon2id LUKS2, so /boot must be separate")
        self.assertTrue(boot[0]["noEncrypt"])
        self.assertNotIn("luksbootkeyfile", (CAL / "settings.conf").read_text(encoding="utf-8"),
                         "no key file may be embedded in the unencrypted /boot initramfs")

    def test_privacy_no_network_lookups(self) -> None:
        for name in ("welcome", "locale"):
            with self.subTest(module=name):
                self.assertEqual(_load(MODULES / f"{name}.conf")["geoip"]["style"], "none")
        welcome = _load(MODULES / "welcome.conf")
        self.assertNotIn("internet", welcome["requirements"]["check"])
        self.assertNotIn("uploadServer", _load(CAL / "branding/asiros/branding.desc"))

    def test_machineid_lets_installed_system_run_first_boot(self) -> None:
        self.assertEqual(_load(MODULES / "machineid.conf")["systemd-style"], "literal-uninitialized")

    def test_unpackfs_source_is_live_squashfs(self) -> None:
        src = _load(MODULES / "unpackfs.conf")["unpack"][0]
        self.assertEqual(src["source"], "/run/live/medium/live/filesystem.squashfs")
        self.assertEqual(src["sourcefs"], "squashfs")


class InstallerIntegrationTests(unittest.TestCase):
    def test_target_setup_removes_live_session_access(self) -> None:
        text = TARGET_SETUP.read_text(encoding="utf-8")
        for needle in (
            "/etc/sudoers.d/90-asiros-live",
            "getty@tty1.service.d/autologin.conf",
            "serial-getty@ttyS0.service.d/autologin.conf",
            "/etc/sddm.conf.d/20-asiros-live-autologin.conf",
            "sddm.service.d/10-asiros-installer-mode.conf",
            "SDDM autologin still configured",
            "/etc/polkit-1/rules.d/49-asiros-live-packagekit.rules",
            "/etc/xdg/kscreenlockerrc",
            "Live screen-lock override still installed",
            "/usr/share/applications/asiros-install.desktop",
            "Live installer launcher still installed",
            "asiros-installer.service",
            "live-boot",
            "passwd -l root",
            "update-initramfs",
            'dpkg -i "${grub_debs[@]}"',
            "grub-gfxpayload-lists_*.deb",
        ):
            with self.subTest(needle=needle):
                self.assertIn(needle, text)

    def test_grub_pc_postinst_never_runs_grub_install(self) -> None:
        # BIOS: grub-pc's postinst runs grub-install for every recorded install device and fails
        # the step if that fails; the Calamares bootloader module installs GRUB afterwards.
        text = TARGET_SETUP.read_text(encoding="utf-8")
        empty = text.index("printf 'grub-pc grub-pc/install_devices multiselect\\n' | debconf-set-selections")
        dpkg_pc = text.index('dpkg -i "${gfxpayload_debs[0]}" "${grub_debs[0]}"', text.index("if ! pkg_installed grub-pc; then"))
        record = text.index('printf \'grub-pc grub-pc/install_devices multiselect %s\\n\' "${grub_pc_device}"')
        self.assertLess(empty, dpkg_pc)
        self.assertLess(dpkg_pc, record)
        self.assertLess(text.index("export DEBIAN_FRONTEND=noninteractive"), dpkg_pc)

    def test_grub_pc_dependency_is_bundled(self) -> None:
        # BIOS installs failed: "grub-pc depends on grub-gfxpayload-lists; however: not installed".
        build = (REPO_ROOT / "scripts/build-rootfs.sh").read_text(encoding="utf-8")
        self.assertIn("apt-get download grub-pc grub-gfxpayload-lists grub-efi-amd64", build)
        self.assertIn("for pkg in grub-pc grub-gfxpayload-lists grub-efi-amd64; do", build)
        text = TARGET_SETUP.read_text(encoding="utf-8")
        self.assertIn('gfxpayload_debs=( "${DEBS}"/grub-gfxpayload-lists_*.deb )', text)
        self.assertIn('pkg_installed grub-pc || die', text)

    def test_grub_menu_installs_only_from_live_and_keeps_serial_second(self) -> None:
        cfg = (REPO_ROOT / "boot/grub/grub.cfg").read_text(encoding="utf-8")
        entries = re.findall(r'^menuentry "([^"]+)"', cfg, flags=re.M)
        self.assertTrue(entries[0].startswith("Try or Install AsirOS"))
        self.assertIn("Serial Console", entries[1], "tests/smoke/qemu-boot-test.py sends one Down")
        # Installing happens only from the live desktop: no boot entry starts the kiosk installer.
        linux_lines = [l for l in cfg.splitlines() if l.strip().startswith("linux ")]
        self.assertFalse([l for l in linux_lines if "asiros.installer=1" in l])
        self.assertFalse([e for e in entries if e.startswith("Install")])
        boot_test = (REPO_ROOT / "tests/smoke/qemu-boot-test.py").read_text(encoding="utf-8")
        marker = re.search(r'GRUB_MENU_MARKER = "([^"]+)"', boot_test).group(1)
        self.assertIn(marker, entries[0])
        self.assertIn("[GRUB_KEY_DOWN, GRUB_KEY_ENTER]", boot_test)
        for line in linux_lines:
            self.assertIn("apparmor=1", line)

    def test_installer_service_is_gated_on_kernel_cmdline(self) -> None:
        unit = (REPO_ROOT / "services/systemd/asiros-installer.service").read_text(encoding="utf-8")
        self.assertIn("ConditionKernelCommandLine=asiros.installer=1", unit)
        self.assertIn("ConditionPathIsDirectory=/run/live/medium", unit)

    def test_sddm_stays_off_in_installer_mode(self) -> None:
        # Desktop image: SDDM would autologin the live user next to the installer kiosk.
        dropin = (REPO_ROOT / "installer/systemd/sddm-installer-mode.conf").read_text(encoding="utf-8")
        self.assertIn("ConditionKernelCommandLine=!asiros.installer=1", dropin)
        build = (REPO_ROOT / "scripts/build-rootfs.sh").read_text(encoding="utf-8")
        self.assertIn("sddm.service.d/10-asiros-installer-mode.conf", build)

    def test_rootfs_build_wires_installer(self) -> None:
        build = (REPO_ROOT / "scripts/build-rootfs.sh").read_text(encoding="utf-8")
        for needle in ("installer-live.list", "installer-target.list", "asiros-installer.service",
                       "apt-get download grub-pc grub-gfxpayload-lists grub-efi-amd64"):
            with self.subTest(needle=needle):
                self.assertIn(needle, build)

    def test_live_only_packages_not_needed_by_target(self) -> None:
        def pkgs(name: str) -> set[str]:
            text = (REPO_ROOT / "base/packages" / name).read_text(encoding="utf-8")
            return {l.strip() for l in text.splitlines() if l.strip() and not l.lstrip().startswith("#")}
        live, target = pkgs("installer-live.list"), pkgs("installer-target.list")
        self.assertFalse(live & target)
        self.assertFalse(live & pkgs("minimal.list"), "minimal.list packages must survive on installed systems")
        self.assertIn("calamares", live)
        self.assertTrue({"grub-pc-bin", "grub-efi-amd64-bin", "cryptsetup-initramfs"} <= target)

    def test_target_setup_never_purges_shared_libraries(self) -> None:
        # Purging e.g. libgl1-mesa-dri would cascade into removing the desktop that depends on it.
        text = TARGET_SETUP.read_text(encoding="utf-8")
        self.assertIn('apt-mark auto "${auto[@]}"', text)
        self.assertIn("for pkg in calamares cage live-boot live-boot-initramfs-tools; do", text)
        self.assertNotIn('apt-get purge -y "${auto[@]}"', text)


if __name__ == "__main__":
    unittest.main()
