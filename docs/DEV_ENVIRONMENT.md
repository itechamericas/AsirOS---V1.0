# AsirOS 1.0 — Development Environment Guide

## 1. Environment Separation Policy

AsirOS strictly separates five environments:
1. **Windows 11 Orchestration Host** — IDE (Cursor / VS Code), Git, documentation, code editing, unit verification. *Never runs Linux rootfs builds.*
2. **Isolated Ubuntu Server LTS Build Environment** — Dedicated **Hyper-V Ubuntu Server 24.04 LTS VM** (recommended) or **WSL2 Ubuntu 24.04 LTS** on native ext4.
3. **AsirOS Root Filesystem Staging** — `/var/lib/asiros-build/` inside the Linux build VM (never inside `/mnt/c` or OneDrive!).
4. **Testing Virtual Machines** — QEMU/KVM (`OVMF` UEFI + `SeaBIOS` BIOS) inside the Linux build VM (with Hyper-V nested virtualization enabled) or Hyper-V Gen 2 test VMs booting `AsirOS-1.0-amd64.iso`.
5. **Production Release Artifacts** — Immutable, signed builds exported from `releases/` with SHA-256 checksums and SBOMs.

---

## 2. Current Host Audit Summary (2026-12-15)

- **Windows Host:** Windows 11 (`10.0.26200`), 22 logical CPUs, 31.6 GB RAM, ~577 GB free on `C:\`.
- **Hyper-V:** `vmms` service is **Running** (`Automatic`). Ready to host an isolated Ubuntu Server 24.04 LTS build VM once executed with Administrator / Hyper-V Admin permissions.
- **WSL2:** Not currently installed.
- **Workspace Location Warning:** Repository lives inside a OneDrive-synced folder. Always clone or `rsync` the repository onto native Linux ext4 inside the Ubuntu build environment (e.g., `~/src/AsirOS`) before running `build-rootfs.sh` or `build-iso.sh`.

---

## 3. Recommended Option A: Isolated Hyper-V Ubuntu Server 24.04 LTS Build VM

Hyper-V is already running on this workstation and provides the strongest isolation, full systemd, native loop devices, real `nftables`/AppArmor testing, and nested virtualization for KVM-accelerated QEMU tests.

### VM Specification
- **Generation:** Generation 2 (UEFI, Secure Boot disabled for custom kernel testing or set to *Microsoft UEFI Certificate Authority* for signed Ubuntu kernels)
- **vCPUs:** 8–12 (out of 22 host logical processors)
- **RAM:** 12 GB static (or 8–16 GB dynamic; 12 GB static recommended when enabling nested virtualization)
- **Virtual Disk:** 120 GB dynamically expanding VHDX (`ext4` on `/`, dedicated `/var/lib/asiros-build`)
- **Network:** Hyper-V `Default Switch` (NAT with internet access + SSH from Windows host)
- **Nested Virtualization:** Enabled (`Set-VMProcessor -VMName AsirOS-Builder -ExposeVirtualizationExtensions $true`) so QEMU/KVM runs at near-native speed inside the Ubuntu VM.

### Provisioning Steps
Run from an **elevated PowerShell** prompt (after reviewing the script):

```powershell
# Inspect current status (non-destructive)
.\infrastructure\windows\provision-windows-host.ps1 -Mode Check

# Print exact Hyper-V VM creation commands or execute when authorized
.\infrastructure\windows\provision-windows-host.ps1 -Mode HyperV-Plan
```

Once Ubuntu Server 24.04 LTS minimal is installed in the VM with OpenSSH Server enabled:

```bash
# Inside the Ubuntu Server LTS build VM:
git clone https://github.com/itechamericas/AsirOS---V1.0.git ~/AsirOS
cd ~/AsirOS
sudo ./scripts/setup-dev-env.sh
```

---

## 4. Alternative Option B: WSL2 Ubuntu 24.04 LTS

If you prefer WSL2 over a full Hyper-V VM:

1. Open an **elevated PowerShell** prompt and install WSL2 + Ubuntu 24.04:
   ```powershell
   wsl --install -d Ubuntu-24.04
   ```
2. Reboot if prompted, create your Linux user, and verify systemd is enabled in `/etc/wsl.conf`:
   ```ini
   [boot]
   systemd=true
   ```
3. Clone the repository into native WSL2 ext4 (`~/AsirOS`, **never** `/mnt/c/...`):
   ```bash
   git clone https://github.com/itechamericas/AsirOS---V1.0.git ~/AsirOS
   cd ~/AsirOS
   sudo ./scripts/setup-dev-env.sh
   ```
4. **WSL2 Caveat:** Loop devices and nested KVM depend on the WSL2 kernel configuration (`nestedVirtualization=true` in `%USERPROFILE%\.wslconfig`). Hyper-V Option A avoids all WSL2 kernel quirks for OS image creation.

---

## 5. Alternative Option C: Remote Ubuntu Server LTS via SSH

Configure `~/.ssh/config` on Windows:

```sshconfig
Host asiros-builder
    HostName <BUILDER_IP_OR_HOSTNAME>
    User <LINUX_USER>
    IdentityFile ~/.ssh/id_ed25519
    IdentitiesOnly yes
```

Then verify connectivity (`ssh asiros-builder uname -a`) and run `sudo ./scripts/setup-dev-env.sh` on the remote host.
