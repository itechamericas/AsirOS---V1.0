#!/usr/bin/env python3
"""AsirOS 1.0 — Phase 4 Desktop ISO QEMU Runtime Checks.

Boots the desktop ISO's live kernel/initrd via QEMU, uploads
``guest-desktop-checks.sh`` over the serial console, runs it as root, and
verifies SDDM, KWin Wayland, XWayland, PipeWire, HiDPI, kwinrulesrc, and the
native Qt 6 app suite.
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import importlib.util
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
GUEST_SCRIPT = HERE / "guest-desktop-checks.sh"
RESULT_RE = re.compile(r"ASIROS_DESKTOP_RESULT pass=(\d+) fail=(\d+) skip=(\d+)")
CHECK_RE = re.compile(r"^CHECK (PASS|FAIL|SKIP) (.*)$", re.MULTILINE)
CHUNK_CHARS = 512


def load_module(name: str, path: Path):
    spec = importlib.util.spec_from_file_location(name, path)
    if spec is None or spec.loader is None:
        raise ImportError(f"cannot load {path}")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    boot = load_module("asiros_qemu_boot_test", HERE / "qemu-boot-test.py")
    runtime = load_module("asiros_qemu_runtime_checks", HERE / "qemu-runtime-checks.py")

    parser = argparse.ArgumentParser(description="AsirOS Phase 4 desktop runtime checks")
    parser.add_argument("--iso", default=boot.DEFAULT_ISO)
    parser.add_argument("--memory", type=int, default=3072, help="guest memory in MiB")
    parser.add_argument("--timeout", type=int, default=300)
    args = parser.parse_args()

    iso_path = Path(args.iso)
    if not iso_path.is_file():
        print(f"[FAIL] ISO not found: {iso_path}", file=sys.stderr)
        return 1
    qemu_bin = shutil.which("qemu-system-x86_64")
    if not qemu_bin:
        print("[FAIL] qemu-system-x86_64 not installed.", file=sys.stderr)
        return 1

    script_bytes = GUEST_SCRIPT.read_bytes()
    script_sha = hashlib.sha256(script_bytes).hexdigest()
    script_b64 = base64.b64encode(script_bytes).decode("ascii")

    with tempfile.TemporaryDirectory(prefix="asiros-desktop-checks-") as workdir_str:
        kernel, initrd = boot.extract_live_boot_files(iso_path, Path(workdir_str))
        cmd = boot.base_qemu_command(qemu_bin, iso_path, args.memory) + [
            "-kernel", str(kernel),
            "-initrd", str(initrd),
            "-append", boot.DIRECT_CMDLINE,
        ]
        print(f"[desktop-checks] Launching QEMU: {' '.join(cmd)}")
        proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        deadline = time.monotonic() + args.timeout
        session = runtime.SerialSession(proc)
        try:
            if not session.wait_for(boot.SHELL_PROMPT, deadline):
                print("[FAIL] Timed out waiting for live shell prompt.", file=sys.stderr)
                return 1
            session.send("rm -f /tmp/gdc.b64 /tmp/gdc.sh")
            for i in range(0, len(script_b64), CHUNK_CHARS):
                session.send(f"printf '%s' '{script_b64[i:i + CHUNK_CHARS]}' >> /tmp/gdc.b64")
            session.send(
                f"base64 -d /tmp/gdc.b64 > /tmp/gdc.sh && "
                f"echo '{script_sha}  /tmp/gdc.sh' | sha256sum -c - && "
                f"chmod +x /tmp/gdc.sh && sudo /tmp/gdc.sh; sudo poweroff"
            )
            match = session.wait_for(RESULT_RE, deadline)
            if not match:
                print("[FAIL] Timed out waiting for desktop check results.", file=sys.stderr)
                return 1
            for status, msg in CHECK_RE.findall(session.text):
                print(f"[{status}] {msg}")
            passed, failed, skipped = map(int, match.groups())
            print(f"[desktop-checks] Summary: pass={passed} fail={failed} skip={skipped}")
            return 0 if failed == 0 else 1
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=10)
                except subprocess.TimeoutExpired:
                    proc.kill()


if __name__ == "__main__":
    raise SystemExit(main())
