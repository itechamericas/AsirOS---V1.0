#!/usr/bin/env python3
"""AsirOS 1.0 — Cross-Platform Repository Integrity & Security Validator.

Verifies repository layout, required documentation, JSON design tokens,
native app manifests, Debian packaging files, LF line endings on Linux scripts,
and absence of hardcoded credentials or insecure APT directives.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent

REQUIRED_FILES = [
    "README.md",
    "INSTALL.md",
    "COMPATIBILITY.md",
    "ARCHITECTURE.md",
    "ROADMAP.md",
    "PROJECT_STATUS.md",
    "SECURITY.md",
    "CONTRIBUTING.md",
    "CHANGELOG.md",
    "LICENSE",
    "install.sh",
    "update.sh",
    "uninstall.sh",
    "Makefile",
    ".gitignore",
    ".gitattributes",
    "base/config/asir-release.env",
    "base/config/os-release",
    "base/config/lsb-release",
    "base/packages/minimal.list",
    "base/apt/ubuntu.sources.template",
    "boot/grub/grub.cfg",
    "security/SECURITY_ARCHITECTURE.md",
    "security/THREAT_MODEL.md",
    "security/nftables/nftables.conf",
    "security/sysctl/99-asiros-hardening.conf",
    "security/apparmor/usr.libexec.asiros-firstboot",
    "desktop/design-system/tokens/tokens.json",
    "desktop/design-system/qml/AsirDesign/AsirTheme.qml",
    "applications/manifests/native-apps.json",
    "packages/asir-base/debian/control",
    "packages/asir-base/debian/rules",
    "packages/asir-branding/debian/control",
    "packages/asir-desktop-meta/debian/control",
    "scripts/setup-dev-env.sh",
    "scripts/build-packages.sh",
    "scripts/build-rootfs.sh",
    "scripts/build-iso.sh",
    "scripts/test-qemu.sh",
    "docs/adr/0001-ubuntu-lts-baseline.md",
    "docs/adr/0002-desktop-compositor-and-ui-stack.md",
    "docs/adr/0003-package-compatibility-strategy.md",
    "docs/adr/0004-iso-build-and-isolation.md",
    "docs/DEV_ENVIRONMENT.md",
    "docs/HARDWARE_REQUIREMENTS.md",
    "docs/PACKAGE_COMPATIBILITY.md",
    "docs/ISO_BUILD_STRATEGY.md",
    "docs/QEMU_TESTING.md",
    "docs/DESIGN_SYSTEM.md",
]

LF_REQUIRED_SUFFIXES = {".sh", ".rules", ".service", ".preset", ".cfg", ".list", ".env", ".qml", ".cpp"}
SECRET_PATTERNS = [
    re.compile(r"BEGIN (RSA|OPENSSH|EC|DSA|PGP) PRIVATE KEY"),
    re.compile(r"(?i)chpasswd\s*<<<\s*['\"]?root:"),
    re.compile(r"\[trusted=yes\]"),
]


def check_required_files(errors: list[str]) -> None:
    for rel in REQUIRED_FILES:
        if not (REPO_ROOT / rel).is_file():
            errors.append(f"Missing required file: {rel}")


def check_json_files(errors: list[str]) -> None:
    json_files = [
        "desktop/design-system/tokens/tokens.json",
        "themes/light/asir-dawn.json",
        "themes/dark/asir-night.json",
        "applications/manifests/native-apps.json",
    ]
    for rel in json_files:
        path = REPO_ROOT / rel
        if not path.is_file():
            continue
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            errors.append(f"Invalid JSON in {rel}: {exc}")
            continue
        if rel == "desktop/design-system/tokens/tokens.json":
            for mode in ("light", "dark"):
                if mode not in data.get("themes", {}):
                    errors.append(f"Design tokens missing '{mode}' theme palette")
            rtl = set(data.get("i18n", {}).get("rtlLocales", []))
            if not {"fa_IR", "ar_SA"}.issubset(rtl):
                errors.append("Design tokens must include Persian (fa_IR) and Arabic (ar_SA) RTL locales")


def check_os_release(errors: list[str]) -> None:
    path = REPO_ROOT / "base/config/os-release"
    if not path.is_file():
        return
    content = path.read_text(encoding="utf-8")
    for expected in ('NAME="AsirOS"', 'VERSION_ID="1.0"', "ID=asiros", 'ID_LIKE="ubuntu debian"'):
        if expected not in content:
            errors.append(f"base/config/os-release missing expected entry: {expected}")


def check_lf_and_security(errors: list[str]) -> None:
    for path in REPO_ROOT.rglob("*"):
        if not path.is_file():
            continue
        if ".git" in path.parts:
            continue
        rel = path.relative_to(REPO_ROOT).as_posix()
        raw = path.read_bytes()

        if path.suffix in LF_REQUIRED_SUFFIXES or path.name in {"Makefile", "rules", "preinst", "postrm", "asiros-firstboot"}:
            if b"\r\n" in raw:
                errors.append(f"CRLF line endings detected in Linux file (must be LF): {rel}")

        if path.suffix in {".sh", ".py", ".conf", ".cfg", ".sources", ".template", ".yml", ".yaml", ".ps1"}:
            if rel == "scripts/verify-repo.py":
                continue
            text = raw.decode("utf-8", errors="ignore")
            for pattern in SECRET_PATTERNS:
                if pattern.search(text):
                    errors.append(f"Security policy violation ({pattern.pattern}) in {rel}")


def check_debian_packages(errors: list[str]) -> None:
    for pkg in ("asir-base", "asir-branding", "asir-desktop-meta"):
        debian_dir = REPO_ROOT / "packages" / pkg / "debian"
        for req in ("control", "rules", "changelog", "copyright"):
            if not (debian_dir / req).is_file():
                errors.append(f"Debian package '{pkg}' missing debian/{req}")


def main() -> int:
    errors: list[str] = []
    check_required_files(errors)
    check_json_files(errors)
    check_os_release(errors)
    check_lf_and_security(errors)
    check_debian_packages(errors)

    if errors:
        print("AsirOS Repository Verification FAILED:", file=sys.stderr)
        for err in errors:
            print(f"  [FAIL] {err}", file=sys.stderr)
        return 1

    print(f"[OK] AsirOS 1.0 repository verification passed ({len(REQUIRED_FILES)} required artifacts verified).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
