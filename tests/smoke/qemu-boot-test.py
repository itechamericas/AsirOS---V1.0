#!/usr/bin/env python3
"""AsirOS 1.0 — Automated QEMU Boot Smoke Test (Phase 2 Milestone 1).

Two boot paths:

* ``--boot direct`` (default): extracts ``/live/vmlinuz`` and ``/live/initrd.img``
  from the ISO and boots them with QEMU ``-kernel``/``-initrd`` so the serial
  console is fully observable. Waits for the live shell prompt, then verifies OS
  identity (/etc/os-release), APT/DPKG availability, and the nftables ruleset.
* ``--boot firmware --mode uefi|bios``: boots the ISO through OVMF (UEFI) or
  SeaBIOS (BIOS) and the GRUB default entry. Passes once the AsirOS login prompt
  and identity banner appear on the serial console. This verifies the firmware,
  bootloader, and boot stack; it does not log in.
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

DEFAULT_ISO = "/var/lib/asiros-build/out/AsirOS-1.0-amd64.iso"
DIRECT_CMDLINE = (
    "boot=live components console=tty0 console=ttyS0,115200n8 "
    "asiros.serial_autologin=1 apparmor=1 security=apparmor ---"
)
SHELL_PROMPT = "asir@asiros:"
LOGIN_PROMPT = "asiros login:"
IDENTITY_BANNER = "AsirOS 1.0 (Dawn)"
DONE_MARKER = "ASIROS_SMOKE_DONE"
# The done marker is split in the typed command so the shell's echo of the
# command cannot match it; only the real command output does.
VERIFY_CMD = (
    b"cat /etc/os-release && dpkg --version && apt --version && "
    b'sudo nft list tables && echo ASIROS_SMOKE""_DONE && sudo poweroff\n'
)
REQUIRED_MARKERS = (
    'NAME="AsirOS"',
    'VERSION_ID="1.0"',
    "Debian 'dpkg'",
    "apt ",
    "asiros_filter",
    DONE_MARKER,
)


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
        buf.append(chunk.decode("utf-8", errors="replace"))
        if marker in "".join(buf):
            return True
    return False


def drain_until_eof(fd: int, deadline: float, buf: list[str]) -> None:
    """Read serial output until the VM closes it (or the deadline passes)."""
    while time.monotonic() < deadline:
        ready, _, _ = select.select([fd], [], [], 0.5)
        if not ready:
            continue
        chunk = os.read(fd, 4096)
        if not chunk:
            return
        buf.append(chunk.decode("utf-8", errors="replace"))


def extract_live_boot_files(iso: Path, workdir: Path) -> tuple[Path, Path]:
    """Copy the live kernel and initrd out of the ISO without mounting it."""
    kernel = workdir / "vmlinuz"
    initrd = workdir / "initrd.img"
    subprocess.run(
        [
            "xorriso", "-osirrox", "on", "-indev", str(iso),
            "-extract", "/live/vmlinuz", str(kernel),
            "-extract", "/live/initrd.img", str(initrd),
        ],
        check=True,
        capture_output=True,
    )
    return kernel, initrd


def base_qemu_command(qemu_bin: str, iso: Path, memory_mb: int) -> list[str]:
    cmd = [
        qemu_bin,
        "-m", str(memory_mb),
        "-smp", "2",
        "-cdrom", str(iso),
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
    return cmd


def firmware_command(
    qemu_bin: str, iso: Path, mode: str, memory_mb: int, temp_files: list[Path]
) -> list[str]:
    cmd = base_qemu_command(qemu_bin, iso, memory_mb) + ["-boot", "d"]
    if mode == "uefi":
        code, var = find_ovmf_pair()
        if not code:
            raise RuntimeError("OVMF firmware not found for UEFI mode.")
        cmd += ["-drive", f"if=pflash,format=raw,readonly=on,file={code}"]
        if var:
            with tempfile.NamedTemporaryFile(prefix="asiros-ovmf-", suffix=".fd", delete=False) as tf:
                vars_copy = Path(tf.name)
            shutil.copyfile(var, vars_copy)
            temp_files.append(vars_copy)
            cmd += ["-drive", f"if=pflash,format=raw,file={vars_copy}"]
    return cmd


def run_direct(proc: subprocess.Popen, deadline: float, chunks: list[str]) -> int:
    assert proc.stdout is not None and proc.stdin is not None
    out_fd = proc.stdout.fileno()
    if not read_until(out_fd, SHELL_PROMPT, deadline, chunks):
        print("[FAIL] Timed out waiting for the AsirOS live shell prompt.", file=sys.stderr)
        print("[debug] transcript tail:\n" + "".join(chunks)[-3000:], file=sys.stderr)
        return 1

    proc.stdin.write(VERIFY_CMD)
    proc.stdin.flush()
    read_until(out_fd, DONE_MARKER, min(deadline, time.monotonic() + 45), chunks)
    drain_until_eof(out_fd, min(deadline, time.monotonic() + 45), chunks)
    proc.wait(timeout=30)

    transcript = "".join(chunks)
    missing = [m for m in REQUIRED_MARKERS if m not in transcript]
    if missing:
        print(f"[FAIL] Missing verification markers in boot transcript: {missing}", file=sys.stderr)
        print("[debug] transcript tail:\n" + transcript[-3000:], file=sys.stderr)
        return 1

    print("[PASS] AsirOS 1.0 live shell verified OS identity, APT, DPKG, and nftables.")
    return 0


def run_firmware(proc: subprocess.Popen, deadline: float, chunks: list[str], mode: str) -> int:
    assert proc.stdout is not None
    out_fd = proc.stdout.fileno()
    if not read_until(out_fd, LOGIN_PROMPT, deadline, chunks):
        print(f"[FAIL] {mode.upper()} boot did not reach the AsirOS login prompt.", file=sys.stderr)
        print("[debug] transcript tail:\n" + "".join(chunks)[-3000:], file=sys.stderr)
        return 1

    transcript = "".join(chunks)
    if IDENTITY_BANNER not in transcript:
        print(f"[FAIL] Login prompt reached but identity banner '{IDENTITY_BANNER}' missing.", file=sys.stderr)
        return 1

    print(f"[PASS] {mode.upper()} firmware boot reached the AsirOS login prompt ({IDENTITY_BANNER}).")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="AsirOS QEMU boot smoke test")
    parser.add_argument("--iso", default=DEFAULT_ISO)
    parser.add_argument("--boot", choices=("direct", "firmware"), default="direct",
                        help="direct: kernel/initrd via -kernel (full shell verification); "
                             "firmware: boot through OVMF/SeaBIOS and GRUB (login verification)")
    parser.add_argument("--mode", choices=("uefi", "bios"), default="uefi",
                        help="firmware type; only used with --boot firmware")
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

    temp_files: list[Path] = []
    try:
        with tempfile.TemporaryDirectory(prefix="asiros-smoke-") as workdir_str:
            workdir = Path(workdir_str)
            if args.boot == "direct":
                try:
                    kernel, initrd = extract_live_boot_files(iso_path, workdir)
                except (subprocess.CalledProcessError, FileNotFoundError) as exc:
                    print(f"[FAIL] Could not extract live kernel/initrd from ISO: {exc}", file=sys.stderr)
                    return 1
                cmd = base_qemu_command(qemu_bin, iso_path, args.memory) + [
                    "-kernel", str(kernel),
                    "-initrd", str(initrd),
                    "-append", DIRECT_CMDLINE,
                ]
            else:
                try:
                    cmd = firmware_command(qemu_bin, iso_path, args.mode, args.memory, temp_files)
                except RuntimeError as exc:
                    print(f"[FAIL] {exc}", file=sys.stderr)
                    return 1

            print(f"[smoke-test] Launching QEMU ({args.boot}/{args.mode}): {' '.join(cmd)}")
            proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            chunks: list[str] = []
            deadline = time.monotonic() + args.timeout
            try:
                if args.boot == "direct":
                    return run_direct(proc, deadline, chunks)
                return run_firmware(proc, deadline, chunks, args.mode)
            finally:
                if proc.poll() is None:
                    proc.terminate()
                    try:
                        proc.wait(timeout=10)
                    except subprocess.TimeoutExpired:
                        proc.kill()
    finally:
        for path in temp_files:
            path.unlink(missing_ok=True)


if __name__ == "__main__":
    raise SystemExit(main())
