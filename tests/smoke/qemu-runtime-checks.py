#!/usr/bin/env python3
"""AsirOS 1.0 — QEMU runtime acceptance checks (Phase 2 + Phase 3 security foundation).

Boots the built ISO's live kernel/initrd directly (same path as
``qemu-boot-test.py --boot direct``), waits for the autologin shell on the serial
console, uploads ``guest-runtime-checks.sh`` over the serial line (base64, chunked,
SHA-256 verified), runs it as root, and reports each ``CHECK`` line.

Exit status: 0 when every check passes, 1 otherwise.

Reuses the boot helpers of ``qemu-boot-test.py`` so both tests boot identically.
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import importlib.util
import os
import re
import select
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
GUEST_SCRIPT = HERE / "guest-runtime-checks.sh"
RESULT_RE = re.compile(r"ASIROS_RUNTIME_RESULT pass=(\d+) fail=(\d+) skip=(\d+)")
CHECK_RE = re.compile(r"^CHECK (PASS|FAIL|SKIP) (.*)$", re.MULTILINE)
CHUNK_CHARS = 512  # well under the 4095-byte canonical tty line limit


def load_boot_helpers():
    spec = importlib.util.spec_from_file_location("asiros_qemu_boot_test", HERE / "qemu-boot-test.py")
    if spec is None or spec.loader is None:
        raise ImportError("cannot load qemu-boot-test.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class SerialSession:
    """Reads the QEMU serial stream and tracks a cursor so old output never re-matches."""

    def __init__(self, proc: subprocess.Popen) -> None:
        assert proc.stdout is not None and proc.stdin is not None
        self.proc = proc
        self.fd = proc.stdout.fileno()
        self.text = ""
        self.cursor = 0

    def _pump(self, timeout: float) -> bool:
        ready, _, _ = select.select([self.fd], [], [], timeout)
        if not ready:
            return True
        chunk = os.read(self.fd, 4096)
        if not chunk:
            return False
        self.text += chunk.decode("utf-8", errors="replace").replace("\r", "")
        return True

    def wait_for(self, pattern: str | re.Pattern, deadline: float) -> re.Match | None:
        regex = re.compile(re.escape(pattern)) if isinstance(pattern, str) else pattern
        while True:
            match = regex.search(self.text, self.cursor)
            if match:
                self.cursor = match.end()
                return match
            if time.monotonic() >= deadline:
                return None
            if not self._pump(min(0.5, max(0.05, deadline - time.monotonic()))):
                return None

    def send(self, line: str) -> None:
        assert self.proc.stdin is not None
        self.proc.stdin.write(line.encode("ascii") + b"\n")
        self.proc.stdin.flush()


def upload_and_run(session: SerialSession, prompt: str, deadline: float) -> re.Match | None:
    payload = GUEST_SCRIPT.read_bytes()
    digest = hashlib.sha256(payload).hexdigest()
    encoded = base64.b64encode(payload).decode("ascii")

    session.send("stty -echo; rm -f /tmp/arc.b64")
    session.wait_for(prompt, deadline)
    for start in range(0, len(encoded), CHUNK_CHARS):
        session.send(f"printf %s '{encoded[start:start + CHUNK_CHARS]}' >> /tmp/arc.b64")
        if not session.wait_for(prompt, deadline):
            return None
    # Marker strings are assembled in the shell so the command echo can never match them.
    session.send(
        "base64 -d /tmp/arc.b64 > /tmp/arc.sh && "
        f"echo '{digest}  /tmp/arc.sh' | sha256sum -c --status && echo UPLOAD\"_OK\" || echo UPLOAD\"_BAD\""
    )
    status = session.wait_for(re.compile(r"UPLOAD_(OK|BAD)"), deadline)
    if not status or status.group(1) != "OK":
        print("[FAIL] Guest script upload corrupted on the serial line (SHA-256 mismatch).", file=sys.stderr)
        return None
    session.send("sudo bash /tmp/arc.sh; sudo poweroff")
    return session.wait_for(RESULT_RE, deadline)


def main() -> int:
    parser = argparse.ArgumentParser(description="AsirOS QEMU runtime acceptance checks")
    parser.add_argument("--iso", default=None, help="ISO path (default: same as qemu-boot-test.py)")
    parser.add_argument("--memory", type=int, default=2048, help="guest memory in MiB")
    parser.add_argument("--timeout", type=int, default=600)
    args = parser.parse_args()

    boot = load_boot_helpers()
    iso = Path(args.iso or boot.DEFAULT_ISO)
    if not iso.is_file():
        print(f"[FAIL] ISO not found: {iso}", file=sys.stderr)
        return 1
    qemu_bin = shutil.which("qemu-system-x86_64")
    if not qemu_bin:
        print("[FAIL] qemu-system-x86_64 not installed.", file=sys.stderr)
        return 1

    lock_fd = boot.acquire_qemu_lock()
    with tempfile.TemporaryDirectory(prefix="asiros-runtime-") as workdir_str:
        try:
            kernel, initrd = boot.extract_live_boot_files(iso, Path(workdir_str))
        except (subprocess.CalledProcessError, FileNotFoundError) as exc:
            print(f"[FAIL] Could not extract live kernel/initrd from ISO: {exc}", file=sys.stderr)
            return 1
        cmd = boot.base_qemu_command(qemu_bin, iso, args.memory) + [
            "-kernel", str(kernel), "-initrd", str(initrd), "-append", boot.DIRECT_CMDLINE,
        ]
        print(f"[runtime-checks] Launching QEMU: {' '.join(cmd)}", flush=True)
        proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        session = SerialSession(proc)
        deadline = time.monotonic() + args.timeout
        try:
            if not session.wait_for(boot.SHELL_PROMPT, deadline):
                print("[FAIL] Timed out waiting for the AsirOS live shell prompt.", file=sys.stderr)
                print("[debug] transcript tail:\n" + session.text[-3000:], file=sys.stderr)
                return 1
            result = upload_and_run(session, boot.SHELL_PROMPT, deadline)
        finally:
            if proc.poll() is None:
                try:
                    proc.wait(timeout=60)
                except subprocess.TimeoutExpired:
                    proc.terminate()
                    try:
                        proc.wait(timeout=10)
                    except subprocess.TimeoutExpired:
                        proc.kill()
    os.close(lock_fd)

    for status, detail in CHECK_RE.findall(session.text):
        print(f"  [{status}] {detail.strip()}")
    if not result:
        print("[FAIL] Runtime checks did not complete.", file=sys.stderr)
        print("[debug] transcript tail:\n" + session.text[-3000:], file=sys.stderr)
        return 1
    passed, failed, skipped = (int(g) for g in result.groups())
    verdict = "PASS" if failed == 0 else "FAIL"
    print(f"[{verdict}] AsirOS runtime checks: {passed} passed, {failed} failed, {skipped} skipped.")
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
