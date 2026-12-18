"""Unit tests validating AsirOS 1.0 Phase 1 foundation, security policies,
package manifests, Debian packaging, and WCAG 2.1 color contrast tokens."""

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]


def _hex_to_rgb(hex_color: str) -> tuple[float, float, float]:
    h = hex_color.lstrip("#")
    if len(h) == 8:
        h = h[2:]
    return tuple(int(h[i : i + 2], 16) / 255.0 for i in (0, 2, 4))


def _relative_luminance(hex_color: str) -> float:
    def channel(c: float) -> float:
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4

    r, g, b = _hex_to_rgb(hex_color)
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)


def contrast_ratio(fg: str, bg: str) -> float:
    l1 = _relative_luminance(fg)
    l2 = _relative_luminance(bg)
    lighter, darker = max(l1, l2), min(l1, l2)
    return (lighter + 0.05) / (darker + 0.05)


class TestAsirOSFoundation(unittest.TestCase):
    def test_os_identity_and_release_env(self) -> None:
        os_rel = (REPO_ROOT / "base/config/os-release").read_text(encoding="utf-8")
        self.assertIn('NAME="AsirOS"', os_rel)
        self.assertIn('VERSION_ID="1.0"', os_rel)
        self.assertIn("ID=asiros", os_rel)
        self.assertIn('ID_LIKE="ubuntu debian"', os_rel)

        rel_env = (REPO_ROOT / "base/config/asir-release.env").read_text(encoding="utf-8")
        self.assertIn('ASIROS_ISO_FILENAME="AsirOS-1.0-amd64.iso"', rel_env)
        self.assertIn("/var/lib/asiros-build", rel_env)

    def test_minimal_package_manifest_hygiene(self) -> None:
        lines = [
            ln.strip()
            for ln in (REPO_ROOT / "base/packages/minimal.list").read_text(encoding="utf-8").splitlines()
            if ln.strip() and not ln.strip().startswith("#")
        ]
        self.assertEqual(len(lines), len(set(lines)), "Duplicate package found in minimal.list")
        for required in (
            "linux-image-generic",
            "systemd",
            "systemd-timesyncd",
            "apt",
            "nftables",
            "apparmor",
            "libpam-pwquality",
            "cracklib-runtime",
            "live-boot",
            "network-manager",
        ):
            self.assertIn(required, lines)
        self.assertNotIn("lsblk", lines, "lsblk is provided by util-linux, not a standalone package")

    def test_apt_pinning_strictly_allowlists_asir_packages(self) -> None:
        pin = (REPO_ROOT / "repositories/apt/99-asiros-pin.pref").read_text(encoding="utf-8")
        self.assertIn("Package: asir-*", pin)
        self.assertIn("Pin-Priority: 600", pin)
        self.assertIn("Package: *", pin)
        self.assertIn("Pin-Priority: -1", pin)

    def test_security_defaults_and_firewall(self) -> None:
        nft = (REPO_ROOT / "security/nftables/nftables.conf").read_text(encoding="utf-8")
        self.assertNotIn("flush ruleset", nft, "Use table-scoped cleanup to preserve Docker/Podman tables")
        self.assertIn("type filter hook input priority filter; policy drop;", nft)
        self.assertIn("ct state established,related accept", nft)
        self.assertIn("udp sport 67 udp dport 68 accept", nft)
        self.assertIn("mld-listener-query", nft)
        self.assertIn("ip6 hoplimit 255", nft)

        sysctl = (REPO_ROOT / "security/sysctl/99-asiros-hardening.conf").read_text(encoding="utf-8")
        for key in (
            "kernel.kptr_restrict = 2",
            "kernel.dmesg_restrict = 1",
            "kernel.yama.ptrace_scope = 1",
            "net.ipv4.tcp_syncookies = 1",
            "net.ipv4.conf.all.rp_filter = 2",
            "fs.suid_dumpable = 0",
        ):
            self.assertIn(key, sysctl)

        preset = (REPO_ROOT / "services/presets/10-asiros.preset").read_text(encoding="utf-8")
        self.assertIn("enable nftables.service", preset)
        self.assertIn("enable apparmor.service", preset)
        self.assertIn("disable ssh.service", preset)

        modprobe = (REPO_ROOT / "kernel/modprobe/asiros-blacklist.conf").read_text(encoding="utf-8")
        self.assertIn("install dccp /bin/false", modprobe)
        self.assertIn("install firewire-core /bin/false", modprobe)

    def test_design_tokens_wcag_contrast_and_rtl(self) -> None:
        tokens = json.loads(
            (REPO_ROOT / "desktop/design-system/tokens/tokens.json").read_text(encoding="utf-8")
        )
        for mode in ("light", "dark"):
            palette = tokens["themes"][mode]
            ratio_canvas = contrast_ratio(palette["textPrimary"], palette["canvas"])
            ratio_surface = contrast_ratio(palette["textPrimary"], palette["surface"])
            ratio_muted = contrast_ratio(palette["textMuted"], palette["canvas"])
            ratio_accent = contrast_ratio(palette["textOnAccent"], palette["accent"])
            ratio_accent_hover = contrast_ratio(palette["textOnAccent"], palette["accentHover"])
            self.assertGreaterEqual(ratio_canvas, 4.5, f"{mode} textPrimary/canvas {ratio_canvas:.2f} < 4.5")
            self.assertGreaterEqual(ratio_surface, 4.5, f"{mode} textPrimary/surface {ratio_surface:.2f} < 4.5")
            self.assertGreaterEqual(ratio_muted, 4.5, f"{mode} textMuted/canvas {ratio_muted:.2f} < 4.5")
            self.assertGreaterEqual(ratio_accent, 4.5, f"{mode} textOnAccent/accent {ratio_accent:.2f} < 4.5")
            self.assertGreaterEqual(ratio_accent_hover, 4.5, f"{mode} textOnAccent/accentHover {ratio_accent_hover:.2f} < 4.5")

        for accent_name, accent_vals in tokens["accents"].items():
            for mode, fg in (("light", "#FFFFFF"), ("dark", "#0B101B")):
                r_base = contrast_ratio(fg, accent_vals[mode])
                r_hover = contrast_ratio(fg, accent_vals[f"{mode}Hover"])
                self.assertGreaterEqual(r_base, 4.5, f"accent {accent_name} {mode} contrast {r_base:.2f} < 4.5")
                self.assertGreaterEqual(r_hover, 4.5, f"accent {accent_name} {mode}Hover contrast {r_hover:.2f} < 4.5")

        rtl = set(tokens["i18n"]["rtlLocales"])
        self.assertTrue({"fa_IR", "fa_AF", "ar_SA"}.issubset(rtl))

    def test_native_apps_manifest_complete(self) -> None:
        manifest = json.loads(
            (REPO_ROOT / "applications/manifests/native-apps.json").read_text(encoding="utf-8")
        )
        ids = {app["id"] for app in manifest["applications"]}
        expected = {
            "asir-files",
            "asir-terminal",
            "asir-settings",
            "asir-store",
            "asir-security",
            "asir-monitor",
            "asir-update",
            "asir-connect",
            "asir-disks",
            "asir-backup",
            "asir-editor",
            "asir-welcome",
            "asir-installer",
            "asir-diagnostics",
            "asir-screenshot",
            "asir-top",
            "asir-calculator",
        }
        self.assertEqual(ids, expected)

    def test_debian_package_diversion_safety(self) -> None:
        preinst = (REPO_ROOT / "packages/asir-base/debian/preinst").read_text(encoding="utf-8")
        postrm = (REPO_ROOT / "packages/asir-base/debian/postrm").read_text(encoding="utf-8")
        self.assertIn("dpkg-divert --package asir-base --add", preinst)
        self.assertIn("/usr/lib/os-release", preinst)
        self.assertNotIn("/etc/issue", preinst, "Must not divert /etc conffiles")
        self.assertIn("dpkg-divert --package asir-base --remove", postrm)

    def test_build_scripts_enforce_isolation_validation_and_strict_mode(self) -> None:
        for script_name in (
            "setup-dev-env.sh",
            "build-packages.sh",
            "build-rootfs.sh",
            "build-iso.sh",
            "test-qemu.sh",
        ):
            raw = (REPO_ROOT / "scripts" / script_name).read_bytes()
            self.assertNotIn(b"\r\n", raw, f"{script_name} contains CRLF")
            content = raw.decode("utf-8")
            self.assertTrue(content.startswith("#!/usr/bin/env bash\n"), f"{script_name} bad shebang")
            self.assertIn("set -euo pipefail", content, f"{script_name} missing strict mode")

        rootfs_script = (REPO_ROOT / "scripts/build-rootfs.sh").read_text(encoding="utf-8")
        self.assertIn("trap unmount_chroot EXIT INT TERM", rootfs_script)
        self.assertIn("assert_no_active_mounts", rootfs_script)
        self.assertIn("stub-resolv.conf", rootfs_script)
        self.assertIn("ConditionKernelCommandLine=asiros.serial_autologin=1", rootfs_script)
        self.assertTrue(re.search(r"ntfs\|fuseblk\|drvfs", rootfs_script))

        iso_script = (REPO_ROOT / "scripts/build-iso.sh").read_text(encoding="utf-8")
        self.assertNotIn("set prefix=($root)/boot/grub", iso_script, "Must keep memdisk prefix for grub-mkstandalone")
        self.assertIn("realpath -m", iso_script)


if __name__ == "__main__":
    unittest.main()
