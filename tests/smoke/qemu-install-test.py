#!/usr/bin/env python3
"""AsirOS 1.0 — end-to-end graphical installer test (Phase 3.5).

1. Boots the ISO's live kernel with ``asiros.installer=1`` (QEMU q35, virtio disk, std VGA,
   USB tablet), waits for Calamares, and drives the wizard over QMP exactly as a user would:
   Welcome -> Location -> Keyboard -> Partitions (erase disk) -> Users -> Summary -> Install.
2. Waits for Calamares to report completion in its session log.
3. Boots the installed disk alone (no ISO, no -kernel), logs in on the serial console with
   the account entered in step 1, and runs ``guest-runtime-checks.sh`` and
   ``guest-install-checks.sh`` as root.

The account password is generated fresh for every run (``secrets``), is never printed, and
only reaches the guest through the installer form and no-echo login/sudo prompts.

GUI coordinates assume Calamares at 1280x800 (QEMU std VGA under cage) with the AsirOS
branding; a screenshot of every step is written to --artifacts for diagnosis.

Exit status: 0 when the install completes and every check passes, 1 otherwise.
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import importlib.util
import json
import os
import re
import secrets
import shutil
import socket
import string
import struct
import subprocess
import sys
import tempfile
import time
import zlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
RUNTIME_SCRIPT = HERE / "guest-runtime-checks.sh"
INSTALL_SCRIPT = HERE / "guest-install-checks.sh"

INSTALL_CMDLINE = (
    "boot=live components console=tty0 console=ttyS0,115200n8 "
    "asiros.serial_autologin=1 asiros.installer=1 apparmor=1 security=apparmor ---"
)
TEST_FULL_NAME = "Test User"
TEST_USER = "tester"
TEST_HOST = "asiros-test"
CHUNK_CHARS = 512
CALAMARES_LOG = "/root/.cache/calamares/session.log"

RUNTIME_RE = re.compile(r"ASIROS_RUNTIME_RESULT pass=(\d+) fail=(\d+) skip=(\d+)")
INSTALL_RE = re.compile(r"ASIROS_INSTALL_RESULT pass=(\d+) fail=(\d+) skip=(\d+)")
CHECK_RE = re.compile(r"^CHECK (PASS|FAIL|SKIP) (.*)$", re.MULTILINE)

# Wizard geometry at 1280x800 (see module docstring).
NEXT = (1135, 782)
ERASE_DISK = (206, 70)
CONFIRM_INSTALL = (745, 427)
# The users page with windowExpanding: fullscreen (branding.desc): fields are 60 px apart from y=50.
FIELDS = {"name": (298, 50), "login": (298, 110), "host": (298, 170), "pw": (298, 230), "pw2": (504, 230)}

QCODES = {" ": ["spc"], "-": ["minus"], ".": ["dot"]}


def load_module(name: str, filename: str):
    spec = importlib.util.spec_from_file_location(name, HERE / filename)
    if spec is None or spec.loader is None:
        raise ImportError(f"cannot load {filename}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def make_password() -> str:
    """Random password that satisfies the installer's pwquality policy (12+, 3 classes)."""
    while True:
        chars = ([secrets.choice(string.ascii_lowercase) for _ in range(12)]
                 + [secrets.choice(string.ascii_uppercase) for _ in range(3)]
                 + [secrets.choice(string.digits) for _ in range(3)])
        secrets.SystemRandom().shuffle(chars)
        pw = "".join(chars)
        # maxrepeat 3 / maxsequence 3: reject runs of 4 equal or 4 consecutive characters.
        ok = True
        for i in range(len(pw) - 3):
            window = [ord(c) for c in pw[i:i + 4]]
            diffs = {b - a for a, b in zip(window, window[1:])}
            if diffs in ({0}, {1}, {-1}):
                ok = False
                break
        if ok:
            return pw


def live_only_packages() -> list[str]:
    # Only the installer apps are purged outright; the rest of installer-live.list is marked
    # automatically installed and stays when the installed profile needs it (Mesa on the desktop).
    return ["calamares", "cage"]


class QMP:
    def __init__(self, path: Path, deadline: float) -> None:
        while True:
            try:
                self.sock = socket.socket(socket.AF_UNIX)
                self.sock.connect(str(path))
                break
            except OSError:
                if time.monotonic() > deadline:
                    raise
                time.sleep(0.5)
        self.f = self.sock.makefile("rw")
        self.f.readline()
        self.cmd("qmp_capabilities")

    def cmd(self, execute: str, **arguments) -> dict:
        self.f.write(json.dumps({"execute": execute, "arguments": arguments}) + "\n")
        self.f.flush()
        while True:
            reply = json.loads(self.f.readline())
            if "return" in reply or "error" in reply:
                return reply

    def key(self, *qcodes: str) -> None:
        self.cmd("send-key", keys=[{"type": "qcode", "data": k} for k in qcodes], **{"hold-time": 80})
        time.sleep(0.2)

    def type(self, text: str) -> None:
        for ch in text:
            if ch in QCODES:
                self.key(*QCODES[ch])
            elif ch.isupper():
                self.key("shift", ch.lower())
            else:
                self.key(ch)
        time.sleep(1.0)  # let the compositor drain queued key events before focus moves

    def click(self, x: int, y: int, width: int = 1280, height: int = 800) -> None:
        def ev(kind: str, data: dict) -> dict:
            return {"type": kind, "data": data}
        self.cmd("input-send-event", events=[ev("abs", {"axis": "x", "value": x * 32767 // width}),
                                             ev("abs", {"axis": "y", "value": y * 32767 // height})])
        time.sleep(0.2)
        self.cmd("input-send-event", events=[ev("btn", {"down": True, "button": "left"})])
        time.sleep(0.1)
        self.cmd("input-send-event", events=[ev("btn", {"down": False, "button": "left"})])
        time.sleep(0.3)

    def fill(self, xy: tuple[int, int], text: str) -> None:
        self.click(*xy)
        self.key("ctrl", "a")
        self.key("delete")
        self.type(text)

    def screenshot(self, png: Path) -> None:
        ppm = png.with_suffix(".ppm")
        self.cmd("screendump", filename=str(ppm))
        time.sleep(0.3)
        try:
            data = ppm.read_bytes()
        except OSError:
            return
        header, dims, _maxval, raw = data.split(b"\n", 3)
        width, height = map(int, dims.split())
        rows = b"".join(b"\x00" + raw[y * width * 3:(y + 1) * width * 3] for y in range(height))

        def chunk(tag: bytes, body: bytes) -> bytes:
            return struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body) & 0xFFFFFFFF)

        png.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                        + chunk(b"IDAT", zlib.compress(rows, 6)) + chunk(b"IEND", b""))
        ppm.unlink()


def qemu_base(qemu_bin: str, memory: int, firmware: str, vars_fd: Path, disk: Path, qmp_sock: Path,
              boot_helpers, disk_bus: str = "virtio") -> list[str]:
    if disk_bus == "scsi":
        # SCSI disk (/dev/sda), as Hyper-V Generation 2 and most physical machines present it.
        disk_args = ["-device", "virtio-scsi-pci,id=scsi0",
                     "-drive", f"file={disk},if=none,id=hd0,format=qcow2",
                     "-device", "scsi-hd,drive=hd0,bus=scsi0.0"]
    else:
        disk_args = ["-drive", f"file={disk},if=virtio,format=qcow2"]
    cmd = [qemu_bin, "-machine", "q35", "-m", str(memory), "-smp", "2", *disk_args,
           "-vga", "std", "-display", "none", "-device", "qemu-xhci", "-device", "usb-tablet",
           "-netdev", "user,id=net0", "-device", "virtio-net-pci,netdev=net0",
           "-qmp", f"unix:{qmp_sock},server=on,wait=off",
           "-serial", "stdio", "-monitor", "none"]
    cmd += ["-enable-kvm", "-cpu", "host"] if os.access("/dev/kvm", os.R_OK | os.W_OK) else ["-cpu", "qemu64"]
    if firmware == "uefi":
        code, _var = boot_helpers.find_ovmf_pair()
        cmd += ["-drive", f"if=pflash,format=raw,readonly=on,file={code}",
                "-drive", f"if=pflash,format=raw,file={vars_fd}"]
    return cmd


def stop(proc: subprocess.Popen, qmp: QMP | None) -> None:
    if proc.poll() is not None:
        return
    try:
        if qmp:
            qmp.cmd("quit")
        proc.wait(timeout=30)
    except Exception:  # noqa: BLE001 - best-effort shutdown
        proc.kill()
        proc.wait(timeout=10)


def shell(session, prompt: str, command: str, deadline: float) -> bool:
    session.send(command)
    return session.wait_for(prompt, deadline) is not None


def upload(session, prompt: str, script: Path, dest: str, deadline: float) -> bool:
    payload = script.read_bytes()
    digest = hashlib.sha256(payload).hexdigest()
    encoded = base64.b64encode(payload).decode("ascii")
    if not shell(session, prompt, f"rm -f {dest}.b64", deadline):
        return False
    for start in range(0, len(encoded), CHUNK_CHARS):
        if not shell(session, prompt, f"printf %s '{encoded[start:start + CHUNK_CHARS]}' >> {dest}.b64", deadline):
            return False
    session.send(f"base64 -d {dest}.b64 > {dest} && echo '{digest}  {dest}' | sha256sum -c --status "
                 "&& echo UPLOAD\"_OK\" || echo UPLOAD\"_BAD\"")
    status = session.wait_for(re.compile(r"UPLOAD_(OK|BAD)"), deadline)
    return bool(status and status.group(1) == "OK")


def run_installer(args, boot, runtime, workdir: Path, disk: Path, vars_fd: Path, password: str,
                  artifacts: Path) -> bool:
    kernel, initrd = boot.extract_live_boot_files(Path(args.iso), workdir)
    qmp_sock = workdir / "install-qmp.sock"
    cmd = qemu_base(args.qemu, args.memory, args.firmware, vars_fd, disk, qmp_sock, boot, args.disk_bus) + [
        "-cdrom", args.iso, "-kernel", str(kernel), "-initrd", str(initrd), "-append", INSTALL_CMDLINE]
    print(f"[install-test] Installer VM: {' '.join(cmd)}", flush=True)
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    session = runtime.SerialSession(proc)
    deadline = time.monotonic() + args.timeout
    qmp = None
    prompt = boot.SHELL_PROMPT
    try:
        if not session.wait_for(prompt, deadline):
            print("[FAIL] Live shell prompt never appeared.", file=sys.stderr)
            return False
        qmp = QMP(qmp_sock, deadline)
        # Calamares is ready once the partition module has scanned the disks.
        ready = False
        while time.monotonic() < deadline:
            # grep reads stdin so it prints 0 (not nothing) before the log exists.
            session.send(f"echo DEV=$(sudo cat {CALAMARES_LOG} 2>/dev/null | grep -c 'devices detected')")
            match = session.wait_for(re.compile(r"DEV=(\d+)"), min(deadline, time.monotonic() + 30))
            if match and int(match.group(1)) > 0:
                ready = True
                break
            time.sleep(5)
        if not ready:
            print("[FAIL] Calamares never finished scanning disks.", file=sys.stderr)
            return False
        time.sleep(8)
        steps = [("welcome", None), ("location", NEXT), ("keyboard", NEXT), ("partition", NEXT),
                 ("erase-disk", ERASE_DISK), ("users", NEXT)]
        for name, target in steps:
            if target:
                qmp.click(*target)
                time.sleep(4)
            qmp.screenshot(artifacts / f"install-{name}.png")
        qmp.fill(FIELDS["name"], TEST_FULL_NAME)
        qmp.fill(FIELDS["login"], TEST_USER)
        qmp.fill(FIELDS["host"], TEST_HOST)
        qmp.fill(FIELDS["pw"], password)
        qmp.fill(FIELDS["pw2"], password)
        qmp.screenshot(artifacts / "install-users-filled.png")
        qmp.click(*NEXT)
        time.sleep(3)
        qmp.screenshot(artifacts / "install-summary.png")
        qmp.click(*NEXT)  # "Install"
        time.sleep(2)
        qmp.click(*CONFIRM_INSTALL)
        print("[install-test] Installation started.", flush=True)
        outcome = None
        while time.monotonic() < deadline:
            time.sleep(15)
            session.send(f"echo RES=$(sudo cat {CALAMARES_LOG} | grep -c 'completion: succeeded')"
                         f"/$(sudo cat {CALAMARES_LOG} | grep -c 'Installation failed:')")
            match = session.wait_for(re.compile(r"RES=(\d+)/(\d+)"), min(deadline, time.monotonic() + 30))
            if match and int(match.group(2)) > 0:
                outcome = "failed"
                break
            if match and int(match.group(1)) > 0:
                outcome = "succeeded"
                break
        qmp.screenshot(artifacts / "install-result.png")
        if outcome != "succeeded":
            session.send(f"sudo grep -A25 'Installation failed:' {CALAMARES_LOG} | head -40")
            session.wait_for(prompt, time.monotonic() + 10)
            print(f"[FAIL] Installation {outcome or 'timed out'}.", file=sys.stderr)
            print("[debug] transcript tail:\n" + session.text[-3000:], file=sys.stderr)
            return False
        print("[install-test] Calamares reports the installation succeeded.", flush=True)
        return True
    finally:
        stop(proc, qmp)


def run_installed(args, boot, runtime, workdir: Path, disk: Path, vars_fd: Path, password: str,
                  artifacts: Path) -> int:
    qmp_sock = workdir / "disk-qmp.sock"
    cmd = qemu_base(args.qemu, args.memory, args.firmware, vars_fd, disk, qmp_sock, boot, args.disk_bus)
    print(f"[install-test] Installed-system VM: {' '.join(cmd)}", flush=True)
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    session = runtime.SerialSession(proc)
    deadline = time.monotonic() + args.timeout
    qmp = None
    prompt = f"{TEST_USER}@{TEST_HOST}:"
    try:
        qmp = QMP(qmp_sock, deadline)
        if not session.wait_for(f"{TEST_HOST} login:", deadline):
            qmp.screenshot(artifacts / "disk-boot.png")
            print("[FAIL] Installed system never reached a login prompt.", file=sys.stderr)
            print("[debug] transcript tail:\n" + session.text[-3000:], file=sys.stderr)
            return 1
        print("[install-test] Installed system booted from disk.", flush=True)
        session.send(TEST_USER)
        if not session.wait_for("Password:", min(deadline, time.monotonic() + 60)):
            print("[FAIL] No password prompt after the username.", file=sys.stderr)
            return 1
        session.send(password)
        if not session.wait_for(prompt, min(deadline, time.monotonic() + 120)):
            print("[FAIL] Login with the installer-created account failed.", file=sys.stderr)
            print("[debug] transcript tail:\n" + session.text[-3000:], file=sys.stderr)
            return 1
        print("[install-test] Logged in as the installer-created user.", flush=True)

        def step(seconds: int) -> float:
            # Interactive steps fail fast so a mismatch never holds the QEMU lock for the whole phase.
            return min(deadline, time.monotonic() + seconds)

        def fail(message: str) -> int:
            print(f"[FAIL] {message}", file=sys.stderr)
            print("[debug] transcript tail:\n" + session.text[-3000:], file=sys.stderr)
            return 1

        if not shell(session, prompt, "stty -echo", step(60)):
            return fail("Shell did not return after 'stty -echo'.")
        session.send("sudo -k; sudo -v")
        # sudo prints "[sudo] password for USER:"; sudo-rs prints "[sudo: authenticate] Password:".
        if not session.wait_for(re.compile(rf"password for {TEST_USER}:|authenticate\] Password:"), step(60)):
            return fail("sudo did not ask for the user's password.")
        session.send(password)
        if not session.wait_for(prompt, step(60)):
            return fail("sudo did not accept the user's password.")
        print("[install-test] sudo accepted the user's password.", flush=True)
        if not (upload(session, prompt, RUNTIME_SCRIPT, "/tmp/grc.sh", step(300))
                and upload(session, prompt, INSTALL_SCRIPT, "/tmp/gic.sh", step(300))):
            return fail("Guest script upload failed.")
        pkgs = " ".join(live_only_packages())
        session.send("sudo -n bash /tmp/grc.sh")
        runtime_result = session.wait_for(RUNTIME_RE, step(600))
        session.send(f"sudo -n bash /tmp/gic.sh {TEST_USER} {TEST_HOST} {args.firmware} {pkgs}")
        install_result = session.wait_for(INSTALL_RE, step(300))
        session.send("sudo -n poweroff")
    finally:
        stop(proc, qmp)

    for status, detail in CHECK_RE.findall(session.text):
        print(f"  [{status}] {detail.strip()}")
    failed = 0
    for label, result in (("runtime", runtime_result), ("install", install_result)):
        if not result:
            print(f"[FAIL] {label} checks did not complete.", file=sys.stderr)
            failed += 1
            continue
        p, f, s = (int(g) for g in result.groups())
        print(f"[{'PASS' if f == 0 else 'FAIL'}] {label} checks: {p} passed, {f} failed, {s} skipped.")
        failed += f
    return 0 if failed == 0 else 1


def main() -> int:
    parser = argparse.ArgumentParser(description="AsirOS graphical installer end-to-end test")
    parser.add_argument("--iso", default=None, help="ISO path (default: same as qemu-boot-test.py)")
    parser.add_argument("--firmware", choices=("uefi", "bios"), default="uefi")
    parser.add_argument("--memory", type=int, default=2560, help="guest memory in MiB")
    parser.add_argument("--disk-size", default="20G")
    parser.add_argument("--disk-bus", choices=("virtio", "scsi"), default="virtio",
                        help="virtio: /dev/vda; scsi: /dev/sda (Hyper-V Gen 2, physical machines)")
    parser.add_argument("--timeout", type=int, default=1800, help="seconds per phase")
    parser.add_argument("--artifacts", default=None, help="directory for step screenshots")
    parser.add_argument("--workdir", default=None,
                        help="parent directory for the target disk image (default: the ISO's directory if writable, else the current one; "
                             "/tmp is often a small tmpfs that the install fills)")
    args = parser.parse_args()

    boot = load_module("asiros_qemu_boot_test", "qemu-boot-test.py")
    runtime = load_module("asiros_qemu_runtime_checks", "qemu-runtime-checks.py")
    args.iso = str(Path(args.iso or boot.DEFAULT_ISO))
    if not Path(args.iso).is_file():
        print(f"[FAIL] ISO not found: {args.iso}", file=sys.stderr)
        return 1
    args.qemu = shutil.which("qemu-system-x86_64")
    if not args.qemu or not shutil.which("qemu-img"):
        print("[FAIL] qemu-system-x86_64 / qemu-img not installed.", file=sys.stderr)
        return 1
    if args.firmware == "uefi" and not boot.find_ovmf_pair()[0]:
        print("[FAIL] OVMF firmware not found for UEFI mode.", file=sys.stderr)
        return 1

    if args.workdir:
        work_parent = Path(args.workdir)
    else:
        iso_dir = Path(args.iso).resolve().parent
        work_parent = iso_dir if os.access(iso_dir, os.W_OK) else Path.cwd()
    work_parent.mkdir(parents=True, exist_ok=True)
    password = make_password()
    lock_fd = boot.acquire_qemu_lock()
    try:
        with tempfile.TemporaryDirectory(prefix="asiros-install-", dir=work_parent) as tmp:
            workdir = Path(tmp)
            artifacts = Path(args.artifacts) if args.artifacts else workdir / "artifacts"
            artifacts.mkdir(parents=True, exist_ok=True)
            disk = workdir / "disk.qcow2"
            subprocess.run(["qemu-img", "create", "-q", "-f", "qcow2", str(disk), args.disk_size], check=True)
            vars_fd = workdir / "OVMF_VARS.fd"
            if args.firmware == "uefi":
                _code, var = boot.find_ovmf_pair()
                if not var:
                    print("[FAIL] OVMF variable store not found.", file=sys.stderr)
                    return 1
                shutil.copyfile(var, vars_fd)
            if not run_installer(args, boot, runtime, workdir, disk, vars_fd, password, artifacts):
                return 1
            return run_installed(args, boot, runtime, workdir, disk, vars_fd, password, artifacts)
    finally:
        os.close(lock_fd)


if __name__ == "__main__":
    raise SystemExit(main())
