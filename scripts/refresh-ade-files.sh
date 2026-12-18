#!/usr/bin/env bash
# AsirOS 1.0 — refresh the ADE desktop files of an installed AsirOS system from a source tree.
#
# AsirOS images do not install ADE as packages: scripts/build-rootfs.sh copies the session,
# shell QML, design system, KWin/SDDM defaults and the compiled shell straight into the image.
# `install.sh --update` runs this script (as root) to replace those same files with a newer
# version. It mirrors the desktop section of build-rootfs.sh WITHOUT the live-ISO-only pieces
# (passwordless live lock, live autologin, live polkit rule, "Install AsirOS" launcher), which
# the installer removes from installed systems and which must never come back.
#
# Usage: refresh-ade-files.sh [--root <dir>] [--native-build <cmake-build-dir>] <source-tree>
#   --root          install below <dir> instead of / (tests)
#   --native-build  a configured and built desktop/shell/native CMake tree to install
set -euo pipefail

ROOT=""
NATIVE_BUILD=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --root)         ROOT="${2:?--root needs a directory}"; shift 2 ;;
        --native-build) NATIVE_BUILD="${2:?--native-build needs a directory}"; shift 2 ;;
        -h|--help)      sed -n '2,15p' "$0"; exit 0 ;;
        -*)             echo "refresh-ade-files: unknown option $1" >&2; exit 2 ;;
        *)              break ;;
    esac
done
SRC="${1:?usage: refresh-ade-files.sh [--root <dir>] [--native-build <dir>] <source-tree>}"
[[ -f "${SRC}/desktop/shell/qml/AsirDesktop.qml" && -x "${SRC}/desktop/session/asiros-session" ]] \
    || { echo "refresh-ade-files: ${SRC} is not an AsirOS source tree." >&2; exit 2; }
if [[ -z "${ROOT}" && "${EUID}" -ne 0 ]]; then
    echo "refresh-ade-files: run as root (sudo)." >&2
    exit 1
fi

log() { printf '[refresh-ade] %s\n' "$*"; }

# /etc files are the administrator's: keep a copy of the old one when it changes.
install_etc() {
    local src="$1" dest="${ROOT}$2"
    if [[ -f "${dest}" ]] && ! cmp -s "${src}" "${dest}"; then
        cp -p "${dest}" "${dest}.asiros-old"
        log "Saved the previous $2 as $2.asiros-old"
    fi
    install -Dm0644 "${src}" "${dest}"
}

D="${SRC}/desktop"

log "Session and system bridge..."
install -Dm0755 "${D}/session/asiros-session" "${ROOT}/usr/libexec/asiros-session"
install -Dm0755 "${D}/session/asiros-shell" "${ROOT}/usr/libexec/asiros-shell"
install -Dm0755 "${D}/session/asiros-launch" "${ROOT}/usr/libexec/asiros-launch"
install -Dm0755 "${D}/session/asiros-system" "${ROOT}/usr/libexec/asiros-system"
install -Dm0755 "${D}/session/asiros-config-migrate" "${ROOT}/usr/libexec/asiros-config-migrate"
install -Dm0644 "${D}/session/asiros-ade.desktop" "${ROOT}/usr/share/wayland-sessions/asiros-ade.desktop"
install -Dm0644 "${D}/session/org.asiros.shell.desktop" "${ROOT}/usr/share/applications/org.asiros.shell.desktop"
install -Dm0644 "${D}/session/asiros-about.desktop" "${ROOT}/usr/share/applications/asiros-about.desktop"
install -Dm0644 "${D}/session/asiros-launch.desktop" "${ROOT}/usr/share/applications/asiros-launch.desktop"
install -Dm0644 "${D}/session/asiros-system.desktop" "${ROOT}/usr/share/applications/asiros-system.desktop"
install -Dm0644 "${D}/session/ade-mimeapps.list" "${ROOT}/usr/share/asiros/xdg/ade-mimeapps.list"
install_etc "${D}/session/ade-mimeapps.list" /etc/xdg/ade-mimeapps.list

log "Shell QML and design system..."
for qml in "${D}"/shell/qml/*.qml; do
    install -Dm0644 "${qml}" "${ROOT}/usr/share/asiros/ade/$(basename "${qml}")"
done
mkdir -p "${ROOT}/usr/share/asiros/qml/AsirDesign"
cp -a "${D}/design-system/qml/AsirDesign/." "${ROOT}/usr/share/asiros/qml/AsirDesign/"
install -Dm0644 "${SRC}/branding/logos/asiros-logo-dark.svg" "${ROOT}/usr/share/asiros/branding/asiros-logo-dark.svg"
install -Dm0644 "${SRC}/branding/logos/asiros-logo-light.svg" "${ROOT}/usr/share/asiros/branding/asiros-logo-light.svg"

log "KWin and login screen..."
install_etc "${D}/compositor/kwinrc.asiros" /etc/xdg/kwinrc
install_etc "${D}/compositor/kwinrulesrc.asiros" /etc/xdg/kwinrulesrc
mkdir -p "${ROOT}/usr/share/kwin-wayland/effects"
rm -rf "${ROOT}/usr/share/kwin-wayland/effects/asiros-overview"
cp -a "${D}/compositor/effects/asiros-overview" "${ROOT}/usr/share/kwin-wayland/effects/"
install_etc "${D}/sddm/10-asiros.conf" /etc/sddm.conf.d/10-asiros.conf
mkdir -p "${ROOT}/usr/share/sddm/themes/asiros"
cp -a "${D}/sddm/theme/." "${ROOT}/usr/share/sddm/themes/asiros/"

if [[ -n "${NATIVE_BUILD}" ]]; then
    log "Compiled shell (asiros-shell-bin and the AsirOS QML module)..."
    DESTDIR="${ROOT}" cmake --install "${NATIVE_BUILD}"
fi

if [[ -z "${ROOT}" ]] && command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database -q /usr/share/applications || true
fi
log "ADE files refreshed. Log out and back in to start the new version."
