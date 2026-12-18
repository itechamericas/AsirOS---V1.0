# Installing AsirOS V1.0 & AsirOS ADE

AsirOS is distributed as **two products from one shared codebase**:

1. **AsirOS V1.0 (Complete Operating System)** — Standalone bootable and installable ISO (`AsirOS-1.0-amd64.iso`) derived from Ubuntu 26.04 LTS (`resolute`).
2. **AsirOS ADE (Standalone Desktop Environment)** — Natively installable Qt 6 / QML + KWin 6 Wayland desktop environment for supported Debian and Ubuntu-based systems, preserving your operating system, user accounts, home files, applications, SSH, and system settings.

Official repository (default branch: `main`):
`https://github.com/itechamericas/AsirOS---V1.0`

---

## Option A — Install Standalone AsirOS ADE on an Existing Linux System

### 1. Download and Inspect the Installer First

Always inspect the installer before running it:

```bash
curl -fsSL https://raw.githubusercontent.com/itechamericas/AsirOS---V1.0/main/install.sh -o install.sh
less install.sh
```

For production installations from **GitHub Releases**, verify both the detached GPG signature and SHA-256 checksum against the release signing key fingerprint before running:

```bash
# Example verification flow for a tagged release v1.0.0:
curl -fsSL https://github.com/itechamericas/AsirOS---V1.0/releases/download/v1.0.0/install.sh -o install.sh
curl -fsSL https://github.com/itechamericas/AsirOS---V1.0/releases/download/v1.0.0/SHA256SUMS -o SHA256SUMS
curl -fsSL https://github.com/itechamericas/AsirOS---V1.0/releases/download/v1.0.0/SHA256SUMS.asc -o SHA256SUMS.asc

# Verify fingerprint independently, then verify signature and checksum:
gpg --show-keys --with-fingerprint asiros-archive-keyring.gpg
gpgv --keyring ./asiros-archive-keyring.gpg SHA256SUMS.asc SHA256SUMS
grep "  install.sh" SHA256SUMS | sha256sum --strict -c -
```

### 2. Run Pre-Flight Checks & Dry Run

Check OS compatibility, CPU architecture (`amd64`), memory, disk space, graphics path, display manager, network backend, and APT/DPKG health without making any changes:

```bash
bash install.sh --check
bash install.sh --dry-run --profile standard
```

### 3. Install AsirOS ADE

```bash
bash install.sh
```

#### Supported Installer Options

| Option | Description |
|---|---|
| `--help` | Display usage and options |
| `--check` | Check compatibility, hardware, display manager, network, and APT/DPKG health only |
| `--dry-run` | Print complete installation plan without modifying the system |
| `--profile core\|standard\|full` | Select metapackage (`asiros-ade-core`, `asiros-ade`, or `asiros-ade-full`; default: `standard`) |
| `--channel stable\|beta` | Select release channel (default: `stable`) |
| `--no-reboot` | Do not reboot automatically (default behavior) |
| `--keep-display-manager` | Preserve existing display manager; skip display manager installation |
| `--local-debs <dir>` | Install from a local SHA-256 verified `.deb` directory built with `./scripts/build-packages.sh --ade-only` |
| `--apt-repo <uri>` | Configure a signed APT repository (`https://` or local `file://`) with `--keyring <file>` |
| `--keyring <file>` | Path to GPG keyring for release/repository signature verification |
| `--from-source` | Build the ADE packages on this machine from the source code (automatic when no signed release is available) |
| `--release-only` | Install only from a signed GitHub release; never build from source |
| `--source-ref <ref>` | Git branch or tag to build with `--from-source` (default: `main`) |
| `--update` | Update an installed ADE (also on AsirOS) to the latest version. Only the ADE packages already installed change; users, the display manager and the boot target are left alone |

> **Current APT repository status:** Direct `sudo apt install asiros-ade` will be advertised once the official public signed APT repository hosting is live. Until then, `bash install.sh` uses a signed GitHub Release when one is published and its keyring is installed; otherwise it builds the packages on your machine from the source code (it adds the Debian packaging tools and marks them auto-installed, so `sudo apt autoremove` can remove them later). You can also build them yourself with `./scripts/build-packages.sh --ade-only` and install with `bash install.sh --local-debs <build-root>/debs`.

> **On AsirOS:** ADE is already part of AsirOS, so a plain `bash install.sh` makes no changes there. To update ADE to the latest version, run `bash install.sh --update`, then log out and back in.

### 4. CLI-to-GUI Installations (Ubuntu Server / Debian CLI)

On systems with no existing graphical login manager:

- `install.sh` detects `Display Manager: none` and asks for explicit authorization before installing `sddm`.
- If the system's default systemd target is `multi-user.target`, `install.sh` asks for explicit authorization before switching to `graphical.target`.
- Autologin is **never** enabled automatically, and SSH connectivity is preserved throughout.

### 5. Logging In

After installation finishes (no automatic reboot is performed):

1. Log out or reboot when convenient (`sudo systemctl reboot`).
2. At your login screen (SDDM, GDM3, LightDM, etc.), select **Asir Desktop Environment (Wayland)** (`/usr/share/wayland-sessions/asiros-ade.desktop`).
3. Sign in using your **existing Linux username and password**.

---

## Guarantees: User Accounts, Data & System Preservation

Installing standalone AsirOS ADE strictly preserves:

- **Existing Linux User Accounts**: Uses system PAM/NSS accounts, existing UIDs/GIDs, passwords, groups, sudo permissions, and enterprise LDAP/AD login. Never creates predefined `asir`/`asiros`/`admin` users.
- **Complete User Data**: Accesses your existing `$HOME` and XDG user directories directly. Never copies, moves, overwrites, or recursively `chown`/`chmod`s personal files, Documents, Git repositories, SSH keys, or browser profiles.
- **Per-User ADE Preferences**: Stored per user under XDG-compliant locations (`~/.config/asiros/`, `~/.local/share/asiros/`, `~/.cache/asiros/`, `~/.local/state/asiros/`). Existing GNOME, KDE Plasma, Cinnamon, and XFCE settings are untouched.
- **Host Operating System Identity**: Never modifies `/etc/os-release`, hostname, kernel, GRUB branding, SSH configuration, firewall policies, or network backend (`NetworkManager` or `systemd-networkd`).
- **Existing Applications**: Automatically discovers existing APT, DPKG, Flatpak, Snap, AppImage, and manual `.desktop` applications from standard XDG directories.

---

## Updating AsirOS ADE

```bash
bash update.sh --check
bash update.sh
```

`update.sh` upgrades only installed `asiros-*` packages via native `apt-get install --only-upgrade` and preserves all user accounts, personal files, and `~/.config/asiros/` preferences.

---

## Safely Uninstalling AsirOS ADE

```bash
bash uninstall.sh --dry-run
bash uninstall.sh
```

- Removes only ADE-owned packages, `/usr/share/wayland-sessions/asiros-ade.desktop`, and ADE repository files recorded in `/var/lib/asiros-ade/install-manifest.json`.
- **Never** runs uncontrolled `apt autoremove`.
- **Never** deletes user accounts, `/home/*`, SSH configs, network settings, or other desktop environments.
- Retains `~/.config/asiros/` by default so you can reinstall later. Pass `--purge-config` to remove only the invoking user's ADE-specific XDG directories.

---

## Option B — Install AsirOS V1.0 Complete Operating System (ISO)

1. Obtain `AsirOS-1.0-amd64.iso` and `AsirOS-1.0-amd64.iso.sha256` from official releases or build from source on Ubuntu 26.04 LTS:
   ```bash
   export ASIROS_BUILD_ROOT=/var/lib/asiros-build
   export ASIROS_PROFILE=desktop
   export ASIROS_UBUNTU_SUITE=resolute
   ./scripts/build-packages.sh
   sudo env ASIROS_BUILD_ROOT="${ASIROS_BUILD_ROOT}" ASIROS_PROFILE=desktop ASIROS_UBUNTU_SUITE=resolute ./scripts/build-rootfs.sh
   sudo env ASIROS_BUILD_ROOT="${ASIROS_BUILD_ROOT}" ASIROS_PROFILE=desktop ASIROS_UBUNTU_SUITE=resolute ./scripts/build-iso.sh
   ```
2. Verify checksum: `sha256sum -c AsirOS-1.0-amd64.iso.sha256`.
3. Boot via UEFI or Legacy BIOS (USB drive or VM) and run the Calamares graphical installer.
