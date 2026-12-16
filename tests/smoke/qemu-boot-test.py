#!/usr/bin/env python3
"""AsirOS 1.0 — Automated QEMU Boot Smoke Test (Phase 2 Milestone 1).

Boots AsirOS-1.0-amd64.iso headlessly over serial console in QEMU/KVM using
non-blocking I/O, selects the Serial Console GRUB menuentry, and verifies
OS identity (/etc/os-release), APT/DPKG availability, and nftables active state.
"""

from __future__ import annotations

import argparse
import os
import select
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path


def find_ovmf_pair() -> tuple[str | None, str | None]:
    pairs = (
        ("/usr/share/OVMF/OVMF_CODE_4M.fd", "/usr/share/OVMF/OVMF_VARS_4M.fd"),
        ("/usr/share/OVMF/OVMF_CODE.fd", "/usr/share/OVMF/OVMF_VARS.fd"),
        ("/usr/share/ovmf/OVMF.fd", None),
    )
    for code, var in pairs:
        if Path(code).is_file() and (var is None or Path(var).is_file()):
            return code, var
    return None, None


def read_until(fd: int, marker: str, deadline: float, buf: list[str]) -> bool:
    while time.monotonic() < deadline:
        remaining = max(0.05, min(0.5, deadline - time.monotonic()))
        ready, _, _ = select.select([fd], [], [], remaining)
        if not ready:
            continue
        chunk = os.read(fd, 4096)
        if not chunk:
            return False
        text = chunk.decode("utf-8", errors="replace")
        buf.append(text)
        if marker in "".join(buf):
            return True
    return False


def main() -> int:
    parser = argparse.ArgumentParser(description="AsirOS QEMU boot smoke test")
    parser.add_argument("--iso", default="/var/lib/asiros-build/out/AsirOS-1.0-amd64.iso")
    parser.add_argument("--mode", choices=("uefi", "bios"), default="uefi")
    parser.add_argument("--timeout", type=int, default=180)
    args = parser.parse_args()

    iso_path = Path(args.iso)
    if not iso_path.is_file():
        print(f"[FAIL] ISO not found: {iso_path}", file=sys.stderr)
        return 1

    qemu_bin = shutil.which("qemu-system-x86_64")
    if not qemu_bin:
        print("[FAIL] qemu-system-x86_64 not installed.", file=sys.stderr)
        return 1

    cmd = [
        qemu_bin,
        "-m", "2048",
        "-smp", "2",
        "-cdrom", str(iso_path),
        "-boot", "d",
        "-nographic",
        "-serial", "stdio",
        "-monitor", "none",
        "-netdev", "user,id=net0",
        "-device", "virtio-net-pci,netdev=net0",
    ]

    if os.access("/dev/kvm", os.R_OK | os.W_OK):
        cmd += ["-enable-kvm", "-cpu", "host"]
    else:
        cmd += ["-cpu", "qemu64"]

    tmp_vars_path: Path | None = None
    if args.mode == "uefi":
        code, var = find_ovmf_pair()
        if not code:
            print("[FAIL] OVMF firmware not found for UEFI mode.", file=sys.stderr)
            return 1
        cmd += ["-drive", f"if=pflash,format=raw,readonly=on,file={code}"]
        if var:
            with tempfile.NamedTemporaryFile(prefix="asiros-ovmf-", suffix=".fd", delete=False) as tf:
                tmp_vars_path = Path(tf.name)
            shutil.copyfile(var, tmp_vars_path)
            cmd += ["-drive", f"if=pflash,format=raw,file={tmp_vars_path}"]

    print(f"[smoke-test] Launching QEMU ({args.mode}): {' '.join(cmd)}")
    proc = subprocess.Popen(
        cmd,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
    )

    chunks: list[str] = []
    deadline = time.monotonic() + args.timeout

    try:
        assert proc.stdout is not None and proc.stdin is not None
        out_fd = proc.stdout.fileno()

        # Select GRUB entry 3 ("Serial Console / Automated QEMU Test") once GRUB menu renders
        if read_until(out_fd, "Try AsirOS 1.0", min(deadline, time.monotonic() + 30), chunks):
            proc.stdin.write(b"\x1b[B\x1b[B\r")
            proc.stdin.flush()

        # Wait for live bash shell prompt (no newline required thanks to os.read)
        if not read_until(out_fd, "asir@asiros:", deadline, chunks):
            print("[FAIL] Timed out waiting for AsirOS 1.0 serial shell prompt.", file=sys.stderr)
            return 1

        verify_cmd = (
            b"cat /etc/os-release && dpkg --version && apt --version && "
            b"sudo nft list tables && echo ASIROS_SMOKE_DONE && sudo poweroff\n"
        )
        proc.stdin.write(verify_cmd)
        proc.stdin.flush()

        read_until(out_fd, "ASIROS_SMOKE_DONE", min(deadline, time.monotonic() + 45), chunks)
        proc.wait(timeout=30)
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                proc.kill()
        if tmp_vars_path and tmp_vars_path.exists():
            tmp_vars_path.unlink(missing_ok=True)

    transcript = "".join(chunks)
    required_markers = ['NAME="AsirOS"', 'VERSION_ID="1.0"', "Debian 'dpkg'", "apt ", "asiros_filter", "ASIROS_SMOKE_DONE"]
    missing = [m for m in required_markers if m not in transcript]
    if missing:
        print(f"[FAIL] Missing verification markers in boot transcript: {missing}", file=sys.stderr)
        return 1

    print("[PASS] AsirOS 1.0 QEMU smoke test verified OS identity, APT, DPKG, and nftables.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
