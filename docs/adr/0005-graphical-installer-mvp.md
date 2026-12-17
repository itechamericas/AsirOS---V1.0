# ADR-0005: Graphical Installer MVP — Calamares from the Ubuntu Archive in a `cage` Kiosk

- **Status:** Accepted
- **Date:** 2026-12-16
- **Roles:** Senior Operating System Engineer, Senior Release Engineer, Senior Security Engineer

---

## Context

Phase 3.5 makes AsirOS installable from the ISO with a graphical installer, before the Asir Desktop Environment (Phase 4) exists. Three questions had to be settled:

1. Which Calamares build to ship.
2. What graphical session runs it on a live system that has no desktop.
3. How the copied live system becomes a normal installed system, with no live-session access left behind.

Constraints:
- The current baseline is Ubuntu 24.04 LTS (`noble`); see ADR-0001.
- Installs must work offline from the ISO alone.
- Security mechanisms must not be weakened (AGNENTS.md engineering rules).

---

## Decision

### 1. Calamares from the Ubuntu archive (3.3.5, Qt 5 / KF5 on `noble`)
- Use the `calamares` package from `noble` universe, configured entirely from `installer/calamares/` (settings, module configs, AsirOS branding).
- No Qt 6 rebuild for now. On `noble` the archive build is Qt 5. Revisit when the baseline moves to `resolute` (ADR-0001), where Calamares builds against Qt 6.
- Package needs the archive does not declare are listed explicitly:
  - `fdisk`: kpmcore's sfdisk backend detects no disks without it.
  - `qml-module-qtquick2`: needed by the slideshow.

### 2. `cage` Wayland kiosk session
- `asiros-installer.service` starts when the kernel command line has `asiros.installer=1` (the "Install AsirOS 1.0" GRUB entry) and the system is a live boot.
- It runs `cage -d -s -- calamares` as root on tty7, through a PAM login session.
- Rendering uses Mesa, with llvmpipe as the fallback for VMs and unknown GPUs.
- "Try AsirOS 1.0 (Dawn)" never starts the installer.
- Why not a minimal X session: it would add Xorg and a window manager to the live image just to host one window. A single-application Wayland kiosk is smaller and has no desktop to escape into.

### 3. Turning the live copy into an installed system
- `unpackfs` copies `live/filesystem.squashfs` to the target.
- `removeuser` deletes the live account before `users` creates the real one, so the first real account gets uid 1000.
- `shellprocess@target-setup` (`installer/scripts/asiros-installer-target-setup`) runs in the target and:
  - installs the firmware-specific GRUB package offline from `.deb`s bundled at build time with `dpkg`: `grub-efi-amd64` replaces the base image's `grub-pc` on UEFI; BIOS keeps `grub-pc`;
  - removes the live sudoers rule, the autologin drop-ins, the unattended-upgrades live mask and the installer unit, and locks root;
  - purges every package in `base/packages/installer-live.list`, plus `live-boot`;
  - regenerates the initramfs and verifies the result. It fails the install if any check fails.
- `machineid` writes `uninitialized`, so systemd generates a new machine ID on first boot and `asiros-firstboot` runs on the installed system.

### 4. Disk layout and encryption
- Erase-disk layout:
  - a 512 MiB EFI system partition (UEFI only), mounted `umask=0077`;
  - a 1 GiB unencrypted ext4 `/boot`;
  - the root partition, ext4 by default or Btrfs with subvolumes.
- With encryption, root is LUKS2 and is unlocked by `cryptsetup-initramfs`.
- `/boot` stays unencrypted because GRUB 2.12 cannot unlock LUKS2 volumes that use Argon2id. No keyfile is placed in the initramfs.

### 5. Privacy
- No GeoIP lookup, no internet requirement check, and no upload or telemetry server in the installer.

---

## Consequences
- The ISO grows by the size of the installer stack. All of it is purged from installed systems.
- The GRUB menu order changes: "Install AsirOS 1.0" is the default entry. "Serial Console" stays the third entry, so existing automation keeps working.
- Until Phase 4, installed systems boot to a text login for the account created in the installer.
- Phase 7 builds the polished Asir Installer on top of this flow. Recovery and rollback are not part of this MVP.
- Calamares 3.3.5 matches mount options on the real filesystem type (`vfat`), not the `efi` key from upstream's example config. Revisit this when the Calamares version changes.
- `tests/smoke/qemu-install-test.py` drives the wizard by screen coordinates at 1280x800. Branding or layout changes must update its coordinates.
