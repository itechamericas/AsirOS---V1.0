# AsirOS 1.0 — Hardware Requirements

## 1. Development & Build Host Requirements

| Resource | Minimum | Recommended | Current Workstation (Observed) |
|---|---|---|---|
| CPU | 4 cores x86_64 with VT-x/AMD-V | 8+ cores x86_64 with nested virtualization | 22 logical CPUs (Exceeds) |
| Memory (RAM) | 16 GB | 32 GB (12 GB allocated to Build VM) | 31.6 GB (Meets Recommended) |
| Storage | 100 GB free SSD/NVMe | 200+ GB free NVMe | ~577 GB free (Exceeds) |
| OS Build Host | Ubuntu Server 24.04 LTS (VM / WSL2 / Native) | Hyper-V Ubuntu Server 24.04 LTS VM | Hyper-V `vmms` running; VM pending setup |
| Network | Broadband (Ubuntu mirror + package caching) | High-speed with local `apt-cacher-ng` | Available |

---

## 2. Target End-User Hardware Requirements (AsirOS 1.0 `x86_64`)

### 2.1 Minimal CLI Profile (Milestone 1 / Server / Recovery)
- **CPU:** 64-bit x86_64 processor (1+ GHz, 1+ core)
- **RAM:** 512 MiB minimum (1 GiB recommended for live ISO)
- **Storage:** 4 GB minimum
- **Firmware:** UEFI 2.3+ (x86_64) or Legacy BIOS

### 2.2 Full Asir Desktop Environment (ADE — Target Production Release)
- **CPU:** Dual-core 64-bit x86_64 (Intel Core i3 / AMD Ryzen 3 or newer recommended)
- **RAM:** 4 GiB minimum / **8 GiB recommended** (16 GiB for developer/container workloads)
- **Storage:** 25 GB minimum / **64+ GB SSD/NVMe recommended**
- **Graphics:** OpenGL ES 3.0 / OpenGL 3.3 or Vulkan 1.1 capable GPU (Intel UHD/Iris/Arc, AMD Radeon/RDNA via Mesa, NVIDIA via open/proprietary driver, or `virtio-gpu` in VMs)
- **Display:** 1280x720 minimum; full HiDPI fractional scaling support up to 4K+ multi-monitor
- **Security Hardware:** UEFI Secure Boot + discrete/firmware TPM 2.0 recommended (graceful fallback on older systems)

---

## 3. Hardware Support & Compatibility Matrix (Evaluation Plan)

| Subsystem | Linux Driver / Stack | Target Phase |
|---|---|---|
| Intel Graphics | `mesa-vulkan-drivers`, `intel-media-va-driver` | Phase 4 / 8 |
| AMD Graphics | `mesa-vulkan-drivers`, `amdgpu`, `firmware-amd-graphics` (`linux-firmware`) | Phase 4 / 8 |
| NVIDIA Graphics | `nvidia-driver` (open kernel modules where supported) via Asir Settings hardware manager | Phase 8 |
| Ethernet & Wi-Fi | `linux-firmware`, NetworkManager, `wpa_supplicant` / `iwd` | Phase 3 / 8 |
| Bluetooth | `bluez`, PipeWire A2DP/HFP | Phase 4 / 8 |
| Audio | `pipewire`, `pipewire-pulse`, `wireplumber`, ALSA UCM | Phase 4 |
| Storage | NVMe, AHCI/SATA, USB mass storage, `udisks2`, `cryptsetup` (LUKS2) | Phase 2 / 7 |
| Printing & Scanning | `cups`, IPP Everywhere (driverless), `sane` | Phase 8 |
| Webcams | UVC (`uvcvideo`), PipeWire camera portal | Phase 8 |
| Laptop Power | `upower`, `power-profiles-daemon`, S0ix / S3 suspend-resume | Phase 5 / 8 |
| Virtual Machines | QEMU/KVM (`virtio-gpu`, `spice-vdagent`, `qemu-guest-agent`), Hyper-V (`linux-cloud-tools`), VirtualBox/VMware | Phase 2 / 4 / 8 |
