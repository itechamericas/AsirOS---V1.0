# AsirOS 1.0 — Bootable ISO Generation Strategy

**Target Artifact:** `releases/AsirOS-1.0-amd64.iso`  
**Boot Compatibility:** Hybrid **UEFI (x86_64)** + **Legacy BIOS (i386-pc)** on USB flash drives (DD/isohybrid) and optical/virtual media (QEMU, Hyper-V, VirtualBox, bare metal).

---

## 1. End-to-End Pipeline

```text
packages/ (asir-base, asir-branding)
   │
   ▼  [1. scripts/build-packages.sh]
/var/lib/asiros-build/debs/*.deb
   │
   ▼  [2. scripts/build-rootfs.sh]
   ├─ mmdebstrap (Ubuntu LTS base into /var/lib/asiros-build/rootfs)
   ├─ Install base/packages/minimal.list (+ profile lists)
   ├─ Install native AsirOS .deb packages
   ├─ Overlay security (nftables, sysctl, AppArmor), networking, systemd presets
   ├─ Configure live-boot + initramfs + verify dpkg --audit
   └─ Emit package manifest (/var/lib/asiros-build/out/AsirOS-1.0-amd64.manifest)
   │
   ▼  [3. scripts/build-iso.sh]
   ├─ Copy vmlinuz + initrd.img into iso-staging/casper/
   ├─ mksquashfs rootfs -> iso-staging/casper/filesystem.squashfs (-comp zstd)
   ├─ Generate filesystem.size & md5sum.txt
   ├─ Build GRUB2 UEFI image (EFI/boot/bootx64.efi + efiboot.img FAT image)
   ├─ Build GRUB2 Legacy BIOS El Torito + hybrid MBR image
   ├─ Assemble hybrid ISO via xorriso
   ├─ Compute SHA256SUMS
   └─ Generate CycloneDX SBOM (syft, if installed; dpkg JSON fallback)
   │
   ▼
/var/lib/asiros-build/out/AsirOS-1.0-amd64.iso
```

---

## 2. Live Boot Architecture (`live-boot` / `casper` Compatible Layout)

- **Initramfs Live Boot:** Uses Debian/Ubuntu `live-boot` (`boot=live components quiet splash`) with `overlayfs` RAM write layer on top of the read-only `filesystem.squashfs`.
- **Serial + Graphical Console Support:** GRUB provides boot entries for:
  1. **Try AsirOS 1.0** (Standard graphical/TTY console)
  2. **AsirOS 1.0 (Safe Graphics / nomodeset)**
  3. **AsirOS 1.0 (Serial Console — Automated QEMU Testing)** (`console=tty0 console=ttyS0,115200n8`)
  4. **UEFI Firmware Settings** (UEFI mode only)
- **Zero Hardcoded Passwords Policy:**
  - During Phase 2 CLI live boot, the live session uses a **locked root password** and enables passwordless **local virtual console autologin** (`live` ephemeral user only inside the read-only live RAM session, with SSH disabled by default on the live ISO so no network-exposed credential exists!).
  - For installed systems (Phase 7+), `Asir Installer` creates the user's chosen account and password (with LUKS2 encryption option) and strips live-session packages cleanly.

---

## 3. Reproducibility & Supply-Chain Artifacts

Every `scripts/build-iso.sh` run outputs:
- `AsirOS-1.0-amd64.iso` — Bootable hybrid image
- `AsirOS-1.0-amd64.iso.sha256` — SHA-256 verification digest
- `AsirOS-1.0-amd64.manifest` — Complete `dpkg-query` installed package + version + architecture inventory
- `AsirOS-1.0-amd64.sbom.cdx.json` — CycloneDX Software Bill of Materials
- `AsirOS-1.0-amd64.buildinfo` — Build timestamp, Git commit SHA, Ubuntu suite, host kernel, tool versions
