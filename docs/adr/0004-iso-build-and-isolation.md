# ADR-0004: Isolated RootFS & Hybrid UEFI/BIOS ISO Build Pipeline

- **Status:** Accepted
- **Date:** 2026-12-15
- **Roles:** Senior Operating System Engineer, Senior DevOps Engineer, Senior Release Engineer

---

## Context

We need an automated, repeatable, version-controlled pipeline to build the AsirOS root filesystem and produce `AsirOS-1.0-amd64.iso` that:
- Never modifies the Windows host or Linux build VM.
- Avoids fragile, opaque monolithic ISO remixers (such as manual `cubic` GUI remixes).
- Works both on local Ubuntu Server LTS build VMs (Hyper-V / WSL2) and headless GitHub Actions CI runners.
- Boots reliably on **UEFI (x86_64)** and **Legacy BIOS (i386-pc)** systems, including QEMU/KVM (`OVMF` and `SeaBIOS`).

---

## Decision

Adopt a transparent, script-driven, 3-stage pipeline:
1. **Stage 1 (`scripts/build-packages.sh`):** Build native AsirOS `.deb` packages (`asir-base`, `asir-branding`, etc.) from `packages/` using `dpkg-buildpackage`, enforce `lintian --fail-on error`, and emit `SHA256SUMS`.
2. **Stage 2 (`scripts/build-rootfs.sh`):** Construct a clean root filesystem in `/var/lib/asiros-build/rootfs` (strictly on a native Linux filesystem, never NTFS/OneDrive) using **`mmdebstrap`** with explicit Ubuntu archive keyring verification (with `debootstrap` fallback), install packages from version-controlled manifests (`base/packages/*.list`), install SHA-256 verified allowlisted native `.deb` packages, apply security/network/systemd overlays, restore the `systemd-resolved` stub symlink, verify `dpkg --audit`, and cleanly unmount all virtual filesystems (`proc`, `sys`, `dev`, `run`) with active-mount assertions before any cleanup.
3. **Stage 3 (`scripts/build-iso.sh`):** Compress the rootfs into `live/filesystem.squashfs` (`live-boot` layout, zstd compression, preserving `/boot` for installer `unpackfs`), extract kernel + initrd into `live/`, build GRUB2 UEFI (`BOOTX64.EFI` inside a single appended FAT16 GPT EFI partition) and Legacy BIOS (`bios.img` + hybrid MBR) boot images using a per-build unique marker file (preventing USB label spoofing), assemble `AsirOS-1.0-amd64.iso` with **`xorriso`**, and emit `SHA256SUMS`, `AsirOS-1.0-amd64.manifest`, `.buildinfo`, and a CycloneDX 1.5 SBOM.
   - *Secure Boot Milestone Note:* Phase 1–2 alpha ISOs use standalone unsigned GRUB EFI for fast VM validation; Phase 3/8 upgrades EFI staging to Canonical's signed `shim-signed` + `grub-efi-amd64-signed` chain for out-of-the-box UEFI Secure Boot.

---

## Consequences
- Every file inside the ISO is traceable to Git commits and signed upstream Ubuntu packages.
- Active-mount verification + `trap` hooks guarantee no leaked chroot bind mounts or host filesystem damage even if a build fails mid-stage.
- Full parity between local developer VM builds and automated CI builds.
