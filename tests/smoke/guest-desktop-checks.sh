#!/usr/bin/env bash
# AsirOS 1.0 — Phase 4 Desktop Runtime Checks (executed inside booted desktop ISO)
set -u

PASS=0
FAIL=0
SKIP=0

pass() { echo "CHECK PASS $*"; PASS=$((PASS + 1)); }
fail() { echo "CHECK FAIL $*"; FAIL=$((FAIL + 1)); }
skip() { echo "CHECK SKIP $*"; SKIP=$((SKIP + 1)); }

# 1. SDDM display manager & AsirOS theme
if systemctl is-active --quiet sddm.service && [[ -f /etc/sddm.conf.d/10-asiros.conf ]]; then
    pass "sddm active with 10-asiros.conf"
else
    fail "sddm not active or 10-asiros.conf missing"
fi

# 2. KWin Wayland compositor
if pgrep -x kwin_wayland >/dev/null 2>&1; then
    pass "kwin_wayland compositor running"
else
    fail "kwin_wayland compositor not running"
fi

# 3. XWayland support for legacy X11 apps
if command -v Xwayland >/dev/null 2>&1; then
    pass "Xwayland binary installed ($(command -v Xwayland))"
else
    fail "Xwayland not installed"
fi

# 4. PipeWire + WirePlumber multimedia stack
if command -v pipewire >/dev/null 2>&1 && command -v wireplumber >/dev/null 2>&1 && command -v wpctl >/dev/null 2>&1; then
    pass "pipewire, wireplumber, and wpctl installed"
else
    fail "pipewire/wireplumber/wpctl missing"
fi

# 5. HiDPI scaling env in ADE session & shell launchers
if grep -q 'QT_ENABLE_HIGHDPI_SCALING="1"' /usr/libexec/asiros-session && \
   grep -q 'QT_ENABLE_HIGHDPI_SCALING="1"' /usr/libexec/asiros-shell; then
    pass "HiDPI scaling enabled in asiros-session and asiros-shell"
else
    fail "QT_ENABLE_HIGHDPI_SCALING missing from session/shell launchers"
fi

# 6. KWin z-order rule installed
if [[ -f /etc/xdg/kwinrulesrc ]] && grep -q '^below=true$' /etc/xdg/kwinrulesrc; then
    pass "kwinrulesrc installed with below=true"
else
    fail "kwinrulesrc missing or lacks below=true"
fi

# 7. Native Qt 6 everyday apps installed and no snapd
MISSING_APPS=()
for bin in dolphin konsole kate spectacle okular gwenview ark epiphany asir-files asir-terminal asir-settings asir-store asir-update asir-disks asir-backup asir-editor asir-screenshot asir-monitor asir-security asir-diagnostics asir-connect asir-welcome asir-top asirtop; do
    command -v "${bin}" >/dev/null 2>&1 || MISSING_APPS+=("${bin}")
done
if [[ ${#MISSING_APPS[@]} -eq 0 ]]; then
    pass "everyday native Qt 6 apps installed"
else
    fail "missing native apps: ${MISSING_APPS[*]}"
fi

if ! dpkg-query -W -f='${Status}' snapd 2>/dev/null | grep -q "install ok installed"; then
    pass "snapd not installed by default"
else
    fail "snapd unexpectedly installed"
fi

# 8. Display path detected; without a GPU render node the shell must use the software backend
GRAPHICS_ENV="$(/usr/libexec/asiros-system graphics-env 2>/dev/null || true)"
TIER="$(sed -n 's/^ASIROS_GRAPHICS_TIER=//p' <<<"${GRAPHICS_ENV}")"
if [[ -z "${TIER}" ]]; then
    fail "asiros-system graphics-env reported no ASIROS_GRAPHICS_TIER"
elif [[ "${TIER}" == "software" || "${TIER}" == "minimal" ]] && \
     ! grep -q '^QT_QUICK_BACKEND=software$' <<<"${GRAPHICS_ENV}"; then
    fail "tier ${TIER} without QT_QUICK_BACKEND=software"
else
    pass "graphics tier ${TIER} detected (render node: $([[ -e /dev/dri/renderD128 ]] && echo yes || echo no))"
fi

echo "ASIROS_DESKTOP_RESULT pass=${PASS} fail=${FAIL} skip=${SKIP}"
[[ "${FAIL}" -eq 0 ]]
