#!/usr/bin/env bash
set -euo pipefail

# AsirOS 1.0 — Native Debian Package Builder
# Builds asir-base and asir-branding .deb packages cleanly in an isolated staging area
# without mutating tracked files inside the Git repository.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/base/config/asir-release.env"

log() { printf '[build-packages] %s\n' "$*"; }
die() { printf '[build-packages] ERROR: %s\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Linux" ]] || die "Must run on Linux."
command -v dpkg-buildpackage >/dev/null 2>&1 || die "dpkg-buildpackage not found. Run sudo ./scripts/setup-dev-env.sh first."
[[ "${ASIROS_UBUNTU_SUITE}" =~ ^(noble|resolute)$ ]] || die "Invalid ASIROS_UBUNTU_SUITE='${ASIROS_UBUNTU_SUITE}' (expected noble or resolute)."

BUILD_ROOT_CANON="$(realpath -m "${ASIROS_BUILD_ROOT}")"
DEB_OUT_DIR="${BUILD_ROOT_CANON}/debs"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/asiros-pkg-build.XXXXXX")"
trap 'rm -rf "${WORK_DIR}"' EXIT

mkdir -p "${DEB_OUT_DIR}"

# --- 1. Stage & Build asir-base ---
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

# --- 2. Stage & Build asir-branding ---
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

# --- 4. Stage & Build asiros-session ---
log "Staging asiros-session..."
SESS_SRC="${WORK_DIR}/asiros-session"
cp -a "${REPO_ROOT}/packages/asiros-session" "${SESS_SRC}"
mkdir -p \
    "${SESS_SRC}/files/usr/libexec" \
    "${SESS_SRC}/files/usr/share/wayland-sessions" \
    "${SESS_SRC}/files/etc/xdg"
cp "${REPO_ROOT}/desktop/session/asiros-session" "${SESS_SRC}/files/usr/libexec/asiros-session"
cp "${REPO_ROOT}/desktop/session/asiros-shell" "${SESS_SRC}/files/usr/libexec/asiros-shell"
cp "${REPO_ROOT}/desktop/session/asiros-system" "${SESS_SRC}/files/usr/libexec/asiros-system"
cp "${REPO_ROOT}/desktop/session/asiros-ade.desktop" "${SESS_SRC}/files/usr/share/wayland-sessions/asiros-ade.desktop"
cp "${REPO_ROOT}/desktop/compositor/kwinrulesrc.asiros" "${SESS_SRC}/files/etc/xdg/kwinrulesrc"
chmod 0755 "${SESS_SRC}/debian/rules" \
    "${SESS_SRC}/files/usr/libexec/asiros-session" \
    "${SESS_SRC}/files/usr/libexec/asiros-shell" \
    "${SESS_SRC}/files/usr/libexec/asiros-system"
log "Building asiros-session .deb..."
(cd "${SESS_SRC}" && dpkg-buildpackage -us -uc -b)

# --- 5. Stage & Build asiros-shell ---
log "Staging asiros-shell..."
SHELL_SRC="${WORK_DIR}/asiros-shell"
cp -a "${REPO_ROOT}/packages/asiros-shell" "${SHELL_SRC}"
mkdir -p "${SHELL_SRC}/files/usr/share/asiros/ade"
cp "${REPO_ROOT}/desktop/shell/qml/"*.qml "${SHELL_SRC}/files/usr/share/asiros/ade/"
chmod 0755 "${SHELL_SRC}/debian/rules"
log "Building asiros-shell .deb..."
(cd "${SHELL_SRC}" && dpkg-buildpackage -us -uc -b)

# --- 6. Stage & Build modular ADE component & asset packages (ADE.md §12) ---
MODULAR_ADE_PKGS=(
    asiros-wallpapers asiros-icons asiros-themes
    asiros-settings asiros-files asiros-terminal
    asiros-store asiros-monitor asiros-security
    asiros-notifications asiros-launcher asiros-control-center
)
for pkg in "${MODULAR_ADE_PKGS[@]}"; do
    log "Staging ${pkg}..."
    PKG_SRC="${WORK_DIR}/${pkg}"
    cp -a "${REPO_ROOT}/packages/${pkg}" "${PKG_SRC}"
    chmod 0755 "${PKG_SRC}/debian/rules"
    log "Building ${pkg} .deb..."
    (cd "${PKG_SRC}" && dpkg-buildpackage -us -uc -b)
done

# --- 7. Stage & Build asiros-desktop metapackage ---
log "Staging asiros-desktop..."
META_SRC="${WORK_DIR}/asiros-desktop"
cp -a "${REPO_ROOT}/packages/asiros-desktop" "${META_SRC}"
chmod 0755 "${META_SRC}/debian/rules"
log "Building asiros-desktop .deb..."
(cd "${META_SRC}" && dpkg-buildpackage -us -uc -b)

# Remove stale package versions before publishing fresh builds + SHA256SUMS manifest
rm -f "${DEB_OUT_DIR}"/asir-base_*.deb "${DEB_OUT_DIR}"/asir-branding_*.deb \
      "${DEB_OUT_DIR}"/asiros-*.deb \
      "${DEB_OUT_DIR}/SHA256SUMS"
cp -f "${WORK_DIR}"/asir-base_*.deb "${WORK_DIR}"/asir-branding_*.deb \
      "${WORK_DIR}"/asiros-*.deb \
      "${DEB_OUT_DIR}/"
(cd "${DEB_OUT_DIR}" && sha256sum asir-base_*.deb asir-branding_*.deb asiros-*.deb > SHA256SUMS)

log "Built packages in ${DEB_OUT_DIR}:"
ls -lh "${DEB_OUT_DIR}"/*.deb

if command -v lintian >/dev/null 2>&1; then
    log "Running lintian quality gate (errors fail build)..."
    for deb in "${DEB_OUT_DIR}"/asir-base_*.deb "${DEB_OUT_DIR}"/asir-branding_*.deb \
               "${DEB_OUT_DIR}"/asiros-*.deb; do
        lintian --fail-on error "${deb}"
    done
fi
