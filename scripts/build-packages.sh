#!/usr/bin/env bash
set -euo pipefail

# AsirOS 1.0 — Native Debian Package Builder
# Builds full-OS packages (asir-base, asir-branding, asiros-desktop) and standalone
# OS-preserving ADE packages (asiros-ade-core, asiros-ade, asiros-ade-full, and all
# modular ADE component/asset packages) cleanly in an isolated staging area without
# mutating tracked files inside the Git repository.
#
# Usage:
#   ./scripts/build-packages.sh [--ade-only]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/base/config/asir-release.env"

log() { printf '[build-packages] %s\n' "$*"; }
die() { printf '[build-packages] ERROR: %s\n' "$*" >&2; exit 1; }

ADE_ONLY="false"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --ade-only) ADE_ONLY="true"; shift ;;
        -h|--help)
            cat <<EOF
Usage: $0 [--ade-only]

  --ade-only   Build only standalone OS-preserving AsirOS ADE .deb packages
               (omits OS-identity packages asir-base, asir-branding, asiros-desktop).
EOF
            exit 0
            ;;
        *) die "Unknown option: $1" ;;
    esac
done

[[ "$(uname -s)" == "Linux" ]] || die "Must run on Linux."
command -v dpkg-buildpackage >/dev/null 2>&1 || die "dpkg-buildpackage not found. Run sudo ./scripts/setup-dev-env.sh first."
if [[ "${ADE_ONLY}" == "false" ]]; then
    [[ "${ASIROS_UBUNTU_SUITE}" =~ ^(noble|resolute)$ ]] || die "Invalid ASIROS_UBUNTU_SUITE='${ASIROS_UBUNTU_SUITE}' (expected noble or resolute)."
fi

BUILD_ROOT_CANON="$(realpath -m "${ASIROS_BUILD_ROOT}")"
DEB_OUT_DIR="${BUILD_ROOT_CANON}/debs"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/asiros-pkg-build.XXXXXX")"
trap 'rm -rf "${WORK_DIR}"' EXIT

mkdir -p "${DEB_OUT_DIR}"

BUILT_PATTERNS=()

build_simple_pkg() {
    local pkg="$1"
    log "Staging & building ${pkg}..."
    local src="${WORK_DIR}/${pkg}"
    cp -a "${REPO_ROOT}/packages/${pkg}" "${src}"
    chmod 0755 "${src}/debian/rules"
    (cd "${src}" && dpkg-buildpackage -us -uc -b)
    BUILT_PATTERNS+=("${pkg}")
}

if [[ "${ADE_ONLY}" == "false" ]]; then
    # --- 1. Stage & Build asir-base (Standalone AsirOS ISO only) ---
    log "Staging asir-base (suite=${ASIROS_UBUNTU_SUITE})..."
    BASE_SRC="${WORK_DIR}/asir-base"
    cp -a "${REPO_ROOT}/packages/asir-base" "${BASE_SRC}"
    mkdir -p \
        "${BASE_SRC}/files/usr/lib" \
        "${BASE_SRC}/files/usr/share/asiros" \
        "${BASE_SRC}/files/etc/apt/preferences.d" \
        "${BASE_SRC}/files/usr/lib/systemd/system-preset" \
        "${BASE_SRC}/files/usr/lib/systemd/system" \
        "${BASE_SRC}/files/usr/lib/systemd/system/apparmor.service.d" \
        "${BASE_SRC}/files/etc/apt/apt.conf.d" \
        "${BASE_SRC}/files/usr/libexec"

    python3 - "${REPO_ROOT}/base/config/os-release" "${BASE_SRC}/files/usr/lib/os-release" "${ASIROS_UBUNTU_SUITE}" <<'PYEOF'
import sys
src, dst, suite = sys.argv[1], sys.argv[2], sys.argv[3]
lines = []
with open(src, "r", encoding="utf-8") as fh:
    for line in fh:
        lines.append(f"UBUNTU_CODENAME={suite}\n" if line.startswith("UBUNTU_CODENAME=") else line)
with open(dst, "w", encoding="utf-8") as out:
    out.writelines(lines)
PYEOF

    cp "${REPO_ROOT}/base/config/lsb-release" "${BASE_SRC}/files/usr/share/asiros/lsb-release"
    cp "${REPO_ROOT}/base/config/issue" "${BASE_SRC}/files/usr/share/asiros/issue"
    cp "${REPO_ROOT}/base/config/motd" "${BASE_SRC}/files/etc/motd"
    cp "${REPO_ROOT}/repositories/apt/99-asiros-pin.pref" "${BASE_SRC}/files/etc/apt/preferences.d/99-asiros-pin.pref"
    cp "${REPO_ROOT}/services/presets/10-asiros.preset" "${BASE_SRC}/files/usr/lib/systemd/system-preset/10-asiros.preset"
    cp "${REPO_ROOT}/services/systemd/asiros-firstboot.service" "${BASE_SRC}/files/usr/lib/systemd/system/asiros-firstboot.service"
    cp "${REPO_ROOT}/services/systemd/apparmor.service.d/10-asiros-live.conf" "${BASE_SRC}/files/usr/lib/systemd/system/apparmor.service.d/10-asiros-live.conf"
    cp "${REPO_ROOT}/configurations/apt/21asiros-auto-upgrades" "${BASE_SRC}/files/etc/apt/apt.conf.d/21asiros-auto-upgrades"
    # Unattended-upgrades must name the real Ubuntu suite: ${distro_codename} resolves to "dawn" on AsirOS.
    sed "s/__UBUNTU_SUITE__/${ASIROS_UBUNTU_SUITE}/g" \
        "${REPO_ROOT}/configurations/apt/52unattended-upgrades-asiros.template" \
        > "${BASE_SRC}/files/etc/apt/apt.conf.d/52unattended-upgrades-asiros"
    chmod 0755 "${BASE_SRC}/files/usr/libexec/asiros-firstboot" "${BASE_SRC}/debian/rules" "${BASE_SRC}/debian/preinst" "${BASE_SRC}/debian/postrm"

    log "Building asir-base .deb..."
    (cd "${BASE_SRC}" && dpkg-buildpackage -us -uc -b)
    BUILT_PATTERNS+=("asir-base")

    # --- 2. Stage & Build asir-branding (Standalone AsirOS ISO only) ---
    log "Staging asir-branding..."
    BRAND_SRC="${WORK_DIR}/asir-branding"
    cp -a "${REPO_ROOT}/packages/asir-branding" "${BRAND_SRC}"
    mkdir -p \
        "${BRAND_SRC}/files/usr/share/pixmaps" \
        "${BRAND_SRC}/files/usr/share/backgrounds/asiros" \
        "${BRAND_SRC}/files/usr/share/asiros/design-system" \
        "${BRAND_SRC}/files/usr/share/asiros/qml/AsirDesign" \
        "${BRAND_SRC}/files/usr/share/plymouth/themes/asiros"

    cp "${REPO_ROOT}/branding/logos/"*.svg "${BRAND_SRC}/files/usr/share/pixmaps/"
    cp "${REPO_ROOT}/wallpapers/"*.svg "${BRAND_SRC}/files/usr/share/backgrounds/asiros/"
    cp "${REPO_ROOT}/desktop/design-system/tokens/tokens.json" "${BRAND_SRC}/files/usr/share/asiros/design-system/tokens.json"
    cp "${REPO_ROOT}/desktop/design-system/qml/AsirDesign/"* "${BRAND_SRC}/files/usr/share/asiros/qml/AsirDesign/"
    cp "${REPO_ROOT}/boot/plymouth/asiros/asiros.plymouth" "${BRAND_SRC}/files/usr/share/plymouth/themes/asiros/asiros.plymouth"
    chmod 0755 "${BRAND_SRC}/debian/rules"

    log "Building asir-branding .deb..."
    (cd "${BRAND_SRC}" && dpkg-buildpackage -us -uc -b)
    BUILT_PATTERNS+=("asir-branding")
fi

# --- 3. Stage & Build asiros-design-system ---
log "Staging asiros-design-system..."
DS_SRC="${WORK_DIR}/asiros-design-system"
cp -a "${REPO_ROOT}/packages/asiros-design-system" "${DS_SRC}"
mkdir -p \
    "${DS_SRC}/files/usr/share/asiros/design-system" \
    "${DS_SRC}/files/usr/share/asiros/qml/AsirDesign"
cp "${REPO_ROOT}/desktop/design-system/tokens/tokens.json" "${DS_SRC}/files/usr/share/asiros/design-system/tokens.json"
cp "${REPO_ROOT}/desktop/design-system/qml/AsirDesign/"* "${DS_SRC}/files/usr/share/asiros/qml/AsirDesign/"
chmod 0755 "${DS_SRC}/debian/rules"
log "Building asiros-design-system .deb..."
(cd "${DS_SRC}" && dpkg-buildpackage -us -uc -b)
BUILT_PATTERNS+=("asiros-design-system")

# --- 4. Stage & Build asiros-compositor (ADE-scoped KWin defaults under /usr/share/asiros/xdg) ---
log "Staging asiros-compositor..."
COMP_SRC="${WORK_DIR}/asiros-compositor"
cp -a "${REPO_ROOT}/packages/asiros-compositor" "${COMP_SRC}"
mkdir -p "${COMP_SRC}/files/usr/share/asiros/xdg"
cp "${REPO_ROOT}/desktop/compositor/kwinrc.asiros" "${COMP_SRC}/files/usr/share/asiros/xdg/kwinrc"
cp "${REPO_ROOT}/desktop/compositor/kwinrulesrc.asiros" "${COMP_SRC}/files/usr/share/asiros/xdg/kwinrulesrc"
mkdir -p "${COMP_SRC}/files/usr/share/kwin-wayland/effects"
cp -a "${REPO_ROOT}/desktop/compositor/effects/asiros-overview" "${COMP_SRC}/files/usr/share/kwin-wayland/effects/"
chmod 0755 "${COMP_SRC}/debian/rules"
log "Building asiros-compositor .deb..."
(cd "${COMP_SRC}" && dpkg-buildpackage -us -uc -b)
BUILT_PATTERNS+=("asiros-compositor")

# --- 5. Stage & Build asiros-themes, asiros-icons, asiros-wallpapers ---
log "Staging asiros-themes..."
THEMES_SRC="${WORK_DIR}/asiros-themes"
cp -a "${REPO_ROOT}/packages/asiros-themes" "${THEMES_SRC}"
mkdir -p "${THEMES_SRC}/files/usr/share/asiros/themes/light" "${THEMES_SRC}/files/usr/share/asiros/themes/dark"
cp "${REPO_ROOT}/themes/light/"*.json "${THEMES_SRC}/files/usr/share/asiros/themes/light/"
cp "${REPO_ROOT}/themes/dark/"*.json "${THEMES_SRC}/files/usr/share/asiros/themes/dark/"
chmod 0755 "${THEMES_SRC}/debian/rules"
(cd "${THEMES_SRC}" && dpkg-buildpackage -us -uc -b)
BUILT_PATTERNS+=("asiros-themes")

log "Staging asiros-icons..."
ICONS_SRC="${WORK_DIR}/asiros-icons"
cp -a "${REPO_ROOT}/packages/asiros-icons" "${ICONS_SRC}"
mkdir -p "${ICONS_SRC}/files/usr/share/asiros/branding" "${ICONS_SRC}/files/usr/share/icons/hicolor/scalable/apps"
cp "${REPO_ROOT}/branding/logos/asiros-logo-dark.svg" "${ICONS_SRC}/files/usr/share/asiros/branding/asiros-logo-dark.svg"
cp "${REPO_ROOT}/branding/logos/asiros-logo-light.svg" "${ICONS_SRC}/files/usr/share/asiros/branding/asiros-logo-light.svg"
cp "${REPO_ROOT}/branding/logos/asiros-logo-dark.svg" "${ICONS_SRC}/files/usr/share/icons/hicolor/scalable/apps/asiros-ade.svg"
chmod 0755 "${ICONS_SRC}/debian/rules"
(cd "${ICONS_SRC}" && dpkg-buildpackage -us -uc -b)
BUILT_PATTERNS+=("asiros-icons")

log "Staging asiros-wallpapers..."
WALL_SRC="${WORK_DIR}/asiros-wallpapers"
cp -a "${REPO_ROOT}/packages/asiros-wallpapers" "${WALL_SRC}"
mkdir -p "${WALL_SRC}/files/usr/share/backgrounds/asiros-ade"
cp "${REPO_ROOT}/wallpapers/"*.svg "${WALL_SRC}/files/usr/share/backgrounds/asiros-ade/"
chmod 0755 "${WALL_SRC}/debian/rules"
(cd "${WALL_SRC}" && dpkg-buildpackage -us -uc -b)
BUILT_PATTERNS+=("asiros-wallpapers")

# --- 6. Stage & Build asiros-session ---
log "Staging asiros-session..."
SESS_SRC="${WORK_DIR}/asiros-session"
cp -a "${REPO_ROOT}/packages/asiros-session" "${SESS_SRC}"
mkdir -p \
    "${SESS_SRC}/files/usr/libexec" \
    "${SESS_SRC}/files/usr/share/wayland-sessions" \
    "${SESS_SRC}/files/usr/share/applications" \
    "${SESS_SRC}/files/usr/share/asiros/xdg"
cp "${REPO_ROOT}/desktop/session/asiros-session" "${SESS_SRC}/files/usr/libexec/asiros-session"
cp "${REPO_ROOT}/desktop/session/asiros-shell" "${SESS_SRC}/files/usr/libexec/asiros-shell"
cp "${REPO_ROOT}/desktop/session/asiros-system" "${SESS_SRC}/files/usr/libexec/asiros-system"
cp "${REPO_ROOT}/desktop/session/asiros-launch" "${SESS_SRC}/files/usr/libexec/asiros-launch"
cp "${REPO_ROOT}/desktop/session/asiros-config-migrate" "${SESS_SRC}/files/usr/libexec/asiros-config-migrate"
cp "${REPO_ROOT}/desktop/session/asiros-ade.desktop" "${SESS_SRC}/files/usr/share/wayland-sessions/asiros-ade.desktop"
cp "${REPO_ROOT}/desktop/session/org.asiros.shell.desktop" "${SESS_SRC}/files/usr/share/applications/org.asiros.shell.desktop"
cp "${REPO_ROOT}/desktop/session/asiros-launch.desktop" "${SESS_SRC}/files/usr/share/applications/asiros-launch.desktop"
cp "${REPO_ROOT}/desktop/session/asiros-system.desktop" "${SESS_SRC}/files/usr/share/applications/asiros-system.desktop"
cp "${REPO_ROOT}/desktop/session/asiros-about.desktop" "${SESS_SRC}/files/usr/share/applications/asiros-about.desktop"
cp "${REPO_ROOT}/desktop/session/ade-mimeapps.list" "${SESS_SRC}/files/usr/share/asiros/xdg/ade-mimeapps.list"
chmod 0755 "${SESS_SRC}/debian/rules" \
    "${SESS_SRC}/files/usr/libexec/asiros-session" \
    "${SESS_SRC}/files/usr/libexec/asiros-shell" \
    "${SESS_SRC}/files/usr/libexec/asiros-system" \
    "${SESS_SRC}/files/usr/libexec/asiros-launch" \
    "${SESS_SRC}/files/usr/libexec/asiros-config-migrate"
log "Building asiros-session .deb..."
(cd "${SESS_SRC}" && dpkg-buildpackage -us -uc -b)
BUILT_PATTERNS+=("asiros-session")

# --- 7. Stage & Build asiros-shell ---
log "Staging asiros-shell..."
SHELL_SRC="${WORK_DIR}/asiros-shell"
cp -a "${REPO_ROOT}/packages/asiros-shell" "${SHELL_SRC}"
mkdir -p "${SHELL_SRC}/files/usr/share/asiros/ade"
cp "${REPO_ROOT}/desktop/shell/qml/"*.qml "${SHELL_SRC}/files/usr/share/asiros/ade/"
chmod 0755 "${SHELL_SRC}/debian/rules"
log "Building asiros-shell .deb..."
(cd "${SHELL_SRC}" && dpkg-buildpackage -us -uc -b)
BUILT_PATTERNS+=("asiros-shell")

# --- 7b. Compiled shell (asiros-shell-bin + AsirOS QML module) ---
# Needs Qt >= 6.8 and KF6 (Debian 13, Ubuntu 26.04). Where they are missing (Ubuntu 24.04)
# the package is skipped and asiros-shell falls back to its single-window QML shell.
QT_DEV_VERSION="$(dpkg-query -W -f='${Version}' qt6-base-dev 2>/dev/null || true)"
if [[ -n "${QT_DEV_VERSION}" ]] && dpkg --compare-versions "${QT_DEV_VERSION}" ge 6.8 \
        && dpkg-query -W -f='${Status}' libkf6windowsystem-dev 2>/dev/null | grep -q "install ok installed" \
        && dpkg-query -W -f='${Status}' libkdecorations3-dev 2>/dev/null | grep -q "install ok installed"; then
    log "Staging asiros-shell-native..."
    NATIVE_SRC="${WORK_DIR}/asiros-shell-native"
    mkdir -p "${NATIVE_SRC}"
    cp -a "${REPO_ROOT}/desktop/shell/native/." "${NATIVE_SRC}/"
    rm -rf "${NATIVE_SRC}/build"
    cp -a "${REPO_ROOT}/packages/asiros-shell-native/debian" "${NATIVE_SRC}/debian"
    chmod 0755 "${NATIVE_SRC}/debian/rules"
    log "Building asiros-shell-native .deb..."
    (cd "${NATIVE_SRC}" && dpkg-buildpackage -us -uc -b)
    BUILT_PATTERNS+=("asiros-shell-native")
else
    log "Skipping asiros-shell-native: needs qt6-base-dev >= 6.8, libkf6windowsystem-dev and libkdecorations3-dev (found qt6-base-dev '${QT_DEV_VERSION:-none}')."
fi

# --- 8. Modular ADE component & standalone metapackages ---
MODULAR_ADE_PKGS=(
    asiros-dock asiros-launcher asiros-control-hub asiros-control-center
    asiros-notifications asiros-workspaces asiros-connect
    asiros-settings asiros-files asiros-terminal
    asiros-store asiros-monitor asiros-security
    asiros-ade-core asiros-ade asiros-ade-full
)
for pkg in "${MODULAR_ADE_PKGS[@]}"; do
    build_simple_pkg "${pkg}"
done

if [[ "${ADE_ONLY}" == "false" ]]; then
    # --- 9. Full AsirOS OS desktop metapackage ---
    build_simple_pkg "asiros-desktop"
fi

# Remove stale package versions before publishing fresh builds + SHA256SUMS manifest
rm -f "${DEB_OUT_DIR}/SHA256SUMS"
for pkg in "${BUILT_PATTERNS[@]}"; do
    rm -f "${DEB_OUT_DIR}/${pkg}_"*.deb
    cp -f "${WORK_DIR}/${pkg}_"*.deb "${DEB_OUT_DIR}/"
done

(
    cd "${DEB_OUT_DIR}"
    shopt -s nullglob
    debs=(asir-*.deb asiros-*.deb)
    (( ${#debs[@]} > 0 )) || die "No .deb artifacts produced in ${DEB_OUT_DIR}."
    sha256sum "${debs[@]}" > SHA256SUMS
)

log "Built packages in ${DEB_OUT_DIR}:"
ls -lh "${DEB_OUT_DIR}"/*.deb

if command -v lintian >/dev/null 2>&1; then
    log "Running lintian quality gate (errors fail build)..."
    for pkg in "${BUILT_PATTERNS[@]}"; do
        for deb in "${DEB_OUT_DIR}/${pkg}_"*.deb; do
            lintian --fail-on error "${deb}"
        done
    done
fi
