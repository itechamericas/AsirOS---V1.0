# ADR-0006: ADE Native Session Architecture and Graphics Tiers

- **Status:** Accepted
- **Date:** 2026-12-17
- **Roles:** Principal Linux Desktop Architect, Senior Wayland Engineer, Senior Graphics Engineer, Senior Linux Systems Engineer
- **Related:** ADR-0001 (Ubuntu LTS baseline), ADR-0002 (KWin + Qt 6/QML shell), directive in [docs/ADE.md](../ADE.md)

---

## Context

The ADE directive (`docs/ADE.md`) asks for a real Linux desktop session that runs on Ubuntu 26.04 LTS, is selectable from the login screen, launches real applications, and does not depend on a browser or Electron. It also requires:

- Milestone 1: a measured environment assessment before implementation.
- No display manager replacement, no system-wide session install, and no VM changes without authorization.
- Detection of graphics capability before advanced effects are enabled. Dedicated GPU access must not be assumed.

ADR-0002 already selected KWin Wayland plus a Qt 6 / QML shell. This ADR records the Milestone 1 assessment and the decisions that follow from it.

## Measured environment (2026-12-17)

Measured read-only on the AsirOS build VM (`asiros-v1-0`, Ubuntu 26.04 LTS, x86_64):

| Item | Result |
|------|--------|
| Hypervisor | `systemd-detect-virt` = `microsoft` (Hyper-V Gen 2) |
| Display adapter | PCI `00:08.0` Microsoft Hyper-V virtual VGA |
| Kernel driver | `hyperv_drm` loaded |
| DRM devices | `/dev/dri/card1` present; **no `/dev/dri/renderD*` node** |
| GPU acceleration | None. Rendering must use Mesa software (llvmpipe) |
| CPU / RAM | 11 vCPU, 5.4 GB RAM total (about 1.8 GB available while builds run) |
| Installed desktop | None on the VM. `/usr/share/wayland-sessions` is absent because the VM is not running an installed desktop |

Consequences:

1. Hyper-V exposes a KMS card without a render node. Hardware OpenGL is unavailable, so Qt Quick must use its software backend and blur, translucency and heavy animation must be off by default.
2. The only graphical proof in this environment is what can be captured from a real session. Graphical success must not be claimed without one.
3. Memory is the limiting resource on the build VM. Desktop idle-memory targets must be measured in an idle session, not during ISO builds.

## Decision

### 1. Compositor: keep KWin 6 Wayland (no custom compositor)

KWin runs as the session compositor (`kwin_wayland --xwayland`). The ADE shell is a separate Qt 6 / QML client. This matches ADR-0002. Writing a compositor from scratch, or moving to wlroots/Smithay now, would rebuild GPU, input and XWayland plumbing that KWin already maintains. Those options are rejected for 1.0.

### 2. Display manager: keep SDDM

SDDM already ships with the AsirOS session config (`Session=asiros-ade`). The directive forbids replacing a display manager without authorization, so SDDM stays. No change is made to the host or VM display manager.

### 3. Shell: Qt 6 / QML on layer-shell, native helper bridge

The shell reads real system state through `/usr/libexec/asiros-system`, which uses standard tools (`wpctl`, `nmcli`, `powerprofilesctl`, `loginctl`, `busctl`, `/proc`, `/sys`). The bridge runs as the session user and never as root. Its actions are allow-listed.

### 4. Graphics tiers (new)

`asiros-system graphics-env` classifies the display path before the session starts. The result is published in the state file as `graphics`, and `AsirSystem.qml` exposes it as `graphicsTier` and `lowResource`.

| Tier | Condition | Session behaviour |
|------|-----------|-------------------|
| `full` | A DRM render node exists (GPU, or virgl/virtio-gpu) | Default effects allowed. Shell may enable blur and translucency. |
| `software` | KMS card present, no render node (Hyper-V `hyperv_drm`, bochs, simpledrm) | `QT_QUICK_BACKEND=software`, `ASIROS_LOW_RESOURCE=1`. Blur and heavy animation off. |
| `minimal` | No DRM device | Same as `software`. The compositor cannot start, so this is diagnostic only. |

`asiros-session` evaluates `graphics-env` before it starts KWin and the shell. A failure in detection falls back to the defaults and never stops the session.

The shell is not yet required to honour `lowResource`. The shell owner must gate blur (`AsirTheme.blurEnabled`) and motion on it. Until then, `software` sessions still run the same effects, only with the software scene graph.

### 5. Applications and packages

Native Qt 6 applications and KDE frameworks are used where they already exist (Dolphin, Kate, Okular, Gwenview, Ark, Falkon, Spectacle). Asir-specific applications are built in Qt/QML/C++ on the Asir Design System. Rust is not adopted at this point because the existing native module (`desktop/shell/native`) and the installer are C++/Qt. Package splitting into `asiros-*` packages (directive section 12) is deferred to Milestone 7 and is not claimed here.

## Alternatives rejected

- **Custom compositor (wlroots or Smithay).** Too much GPU and input maintenance for 1.0. See ADR-0002.
- **Full KDE Plasma session as the desktop.** Conflicts with the directive's requirement for an original shell. Only the KDE infrastructure is reused.
- **Replace SDDM with greetd or another login manager now.** Requires authorization, and the current SDDM autologin path already works in the ISO build.
- **Assume GPU acceleration in all VMs.** Rejected. Hyper-V on this host has no render node, so the software tier is the tested baseline.

## Consequences

- The session is not yet a complete desktop. The shell is in progress, and the directive's Milestones 2–9 remain open.
- Runtime graphical verification needs a desktop ISO built from a known commit and a graphical capture. `make desktop-checks` now includes a graphics-tier check, but it has not been run on the VM.
- The shell owner must consume `graphicsTier` / `lowResource` before the default blur and animation settings are considered tested on Hyper-V.
- The decision to keep KWin and SDDM is reversible only with an ADR update and explicit authorization.

## Open items (not claimed as done)

- Idle RAM, idle CPU, startup time and launch-time measurements in an idle desktop session.
- Software-tier frame-rate measurement under llvmpipe.
- `lintian` for the planned `asiros-*` package split.
- Desktop portal (`xdg-desktop-portal`) behaviour under the Hyper-V VM.
