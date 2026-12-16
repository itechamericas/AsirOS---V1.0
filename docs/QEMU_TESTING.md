# AsirOS 1.0 — QEMU/KVM Testing & Verification Guide

All AsirOS builds must be validated inside isolated virtual machines before any milestone is marked complete.

---

## 1. Prerequisites (Installed by `scripts/setup-dev-env.sh`)

- `qemu-system-x86` (`qemu-system-x86_64`)
- `ovmf` (`/usr/share/OVMF/OVMF_CODE_4M.fd` or `/usr/share/OVMF/OVMF_CODE.fd`)
- `qemu-utils` (`qemu-img`)
- KVM access (`/dev/kvm` readable by current user in `kvm` group; script automatically falls back to TCG software emulation if nested KVM is unavailable)

---

## 2. Interactive Boot Testing

### UEFI Mode (Primary Target)
```bash
./scripts/test-qemu.sh --mode uefi --iso /var/lib/asiros-build/out/AsirOS-1.0-amd64.iso
```

### Legacy BIOS Mode
```bash
./scripts/test-qemu.sh --mode bios --iso /var/lib/asiros-build/out/AsirOS-1.0-amd64.iso
```

### Headless Serial Console Mode (SSH / CI Friendly)
```bash
./scripts/test-qemu.sh --mode uefi --headless --iso /var/lib/asiros-build/out/AsirOS-1.0-amd64.iso
```

---

## 3. Automated Milestone 1 Smoke Test

Once the ISO is built inside the Ubuntu environment, run the automated boot verifier:

```bash
# Live shell verification (kernel/initrd booted directly, full serial verification)
python3 tests/smoke/qemu-boot-test.py --iso /var/lib/asiros-build/out/AsirOS-1.0-amd64.iso --boot direct

# Firmware + GRUB boot verification (reaches the AsirOS login prompt)
python3 tests/smoke/qemu-boot-test.py --iso /var/lib/asiros-build/out/AsirOS-1.0-amd64.iso --boot firmware --mode uefi
python3 tests/smoke/qemu-boot-test.py --iso /var/lib/asiros-build/out/AsirOS-1.0-amd64.iso --boot firmware --mode bios
```

### What the Smoke Test Verifies
1. Boots ISO via QEMU with serial console capture (`ttyS0`).
2. Confirms kernel & systemd reach multi-user target within timeout.
3. Verifies `/etc/os-release` contains `NAME="AsirOS"`, `VERSION_ID="1.0"`, and `ID=asiros`.
4. Verifies `dpkg --version` and `apt --version` execute cleanly (`exit 0`).
5. Captures `systemd-analyze` boot time and `free -m` idle memory into a timestamped benchmark log (`build/test-results/`).
6. Shuts down VM cleanly without hanging.

---

## 4. Testing in Windows Hyper-V (Optional Secondary Validation)

After exporting `AsirOS-1.0-amd64.iso` to Windows:
1. Create a **Generation 2** Hyper-V VM (4 GB RAM, 4 vCPUs, 30 GB VHDX).
2. Set Secure Boot template to **Microsoft UEFI Certificate Authority** (or disable during unsigned alpha builds).
3. Attach `AsirOS-1.0-amd64.iso` as virtual DVD and boot.
