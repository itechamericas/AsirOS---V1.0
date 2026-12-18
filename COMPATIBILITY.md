# AsirOS ADE 1.0 — Compatibility Matrix

AsirOS ADE requires **Qt 6 (6.4+/6.8+)**, **KWin 6 Wayland**, **Wayland layer-shell**, and **PipeWire**. Rather than assuming every Debian-based distribution is compatible, `install.sh` inspects `/etc/os-release` and `dpkg --print-architecture` and safely rejects unsupported targets before making any changes.

---

## Operating System Compatibility Matrix (`amd64` / `x86_64`)

| Distribution | Release / Codename | Base Suite | Status | Notes |
|---|---|---|---|---|
| **AsirOS 1.0** | `dawn` | Ubuntu 26.04 (`resolute`) | **Verified Primary** | Full ISO + native ADE build target |
| **Ubuntu 26.04 LTS** (Desktop, Server, Minimal, Kubuntu, Xubuntu, Lubuntu) | `resolute` | `resolute` | **Verified Primary** | Primary development & package verification host (Qt 6.10, KWin 6 Wayland) |
| **Ubuntu 24.04 LTS** (Desktop, Server, Minimal, flavors) | `noble` | `noble` | **Supported Packaging Target** | Separate `noble` package suite; never mixed with Debian packages |
| **Debian 13** (Desktop & CLI-only) | `trixie` | `trixie` | **Compatible Target** | Ships Qt 6.8 + KWin 6 Wayland; built in isolated Debian container CI |
| **Linux Mint 22.x / 23.x** | Ubuntu `noble` / `resolute` base | Mapped via `UBUNTU_CODENAME` | **Compatible (Ubuntu base)** | Uses Ubuntu base suite; existing Cinnamon/MATE/XFCE preserved |
| **Linux Mint Debian Edition (LMDE)** | `gigi` (Debian 13 `trixie` base) | `trixie` | **Compatible (Debian base)** | Uses Debian `trixie` suite; never mixes Ubuntu repos |
| **Zorin OS** | Ubuntu `noble` / `resolute` base | Mapped via `UBUNTU_CODENAME` | **Compatible (Ubuntu base)** | Uses matching Ubuntu base suite |
| **Ubuntu 22.04 LTS & older** | `jammy`, `focal` | — | **Unsupported (Rejected)** | Lacks KWin 6 / Qt 6 Wayland layer-shell stack |
| **Debian 12 & older** | `bookworm`, `bullseye` | — | **Unsupported (Rejected)** | Ships Plasma 5 / Qt 5; safely rejected before changes |
| **Non-Debian Linux** (Fedora, Arch, Alpine, openSUSE, RHEL) | Any | — | **Unsupported (Rejected)** | APT/DPKG native packages not applicable; safely rejected |

---

## CPU Architecture Support

| Architecture | Status |
|---|---|
| `amd64` (`x86_64`) | **Supported** (primary target) |
| `arm64` (`aarch64`) | Planned (currently rejected safely by `install.sh`) |
| `i386` / other | Unsupported (rejected safely by `install.sh`) |

---

## Display Managers & Coexisting Desktop Environments

| Component | Behavior |
|---|---|
| **SDDM**, **GDM3**, **LightDM**, **LXDM**, **greetd** | Preserved if already installed; ADE registers `/usr/share/wayland-sessions/asiros-ade.desktop`. |
| **CLI-only (no display manager)** | `install.sh` offers to install `sddm` (and optionally switch to `graphical.target`) only with explicit authorization. Use `--keep-display-manager` to skip. |
| **GNOME, KDE Plasma, Cinnamon, XFCE, MATE** | Fully preserved. ADE places its KWin defaults and MIME rules under `/usr/share/asiros/xdg/` and prepends that directory to `XDG_CONFIG_DIRS` only inside ADE sessions so other DE configs are never overwritten. |

---

## Network Backends

| Backend | Read Support | Live GUI Editing | Preservation |
|---|---|---|---|
| **NetworkManager** (`nmcli`) | Full (multi-interface, IPv4, gateway, DNS, Wi-Fi scan) | Full (DHCP, static IPv4/CIDR, gateway, DNS, Wi-Fi toggle) | Preserved |
| **systemd-networkd** / **netplan** / **ifupdown** | Full interface/IP read via `ip -j addr` & `systemctl` | Read-only (clearly indicated in Settings > Network) | Preserved — ADE never replaces `systemd-networkd` |

---

## Application Discovery & Formats

ADE (`AsirAppGrid.qml` + `/usr/libexec/asiros-launch`) discovers `.desktop` entries live from standard XDG directories:

- APT / DPKG / `.deb` packages (`/usr/share/applications`, `/usr/local/share/applications`)
- User-local & AppImage desktop entries (`${XDG_DATA_HOME:-~/.local/share}/applications`)
- Flatpak system & user exports (`/var/lib/flatpak/exports/share/applications`, `${XDG_DATA_HOME}/flatpak/exports/share/applications`)
- Snap desktop entries (`/var/lib/snapd/desktop/applications`)
- Custom `XDG_DATA_DIRS` paths

---

## Testing & Verification Transparency

- **Automated unit tests (`tests/unit/`)**: Validate OS/arch compatibility detection, unsupported-distro rejection, package control metadata, OS-preservation invariants, XDG per-user migration, and `systemd-networkd` fallback.
- **Automated integration & data-preservation test (`tests/integration/test_ade_install_preservation.sh`)**: Verifies package builds (`dpkg-buildpackage` + `lintian`), signed APT repo generation (`reprepro` + `gpgv`), SHA-256 & GPG rejection on tampered artifacts, and checksum/permission preservation across simulated multi-user and OS fixtures.
- **Live desktop boot testing**: Full QEMU/KVM UEFI + BIOS boot verification is maintained for the standalone AsirOS ISO; cross-distro live GUI sessions on Debian 13, Ubuntu 24.04, Linux Mint, and Zorin OS should be verified per release before marking a tagged release stable.
