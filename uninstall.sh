#!/usr/bin/env bash
# AsirOS ADE 1.0 — Safe Manifest-Driven Uninstaller
#
# Removes ONLY ADE-owned packages, session registrations, and ADE APT source files
# while strictly preserving:
#   - All Linux user accounts and home directories (/home/*)
#   - All personal files, SSH keys, browser profiles, and application data
#   - Existing desktop environments (GNOME, KDE Plasma, Cinnamon, XFCE, etc.)
#   - Shared dependencies needed by other applications (NEVER runs apt autoremove)
#   - Host OS identity (/etc/os-release), network settings, SSH, and firewall
#
# By default, retains ~/.config/asiros/ so users can reinstall ADE later.
# Pass --purge-config to explicitly remove only ADE-specific user preferences.
set -euo pipefail

readonly MANIFEST_FILE="/var/lib/asiros-ade/install-manifest.json"
DRY_RUN="false"
PURGE_CONFIG="false"
ASSUME_YES="false"

info() { printf '[uninstall] %s\n' "$*"; }
ok()   { printf '[OK]        %s\n' "$*"; }
warn() { printf '[WARN]      %s\n' "$*" >&2; }
err()  { printf '[ERROR]     %s\n' "$*" >&2; }
die()  { err "$*"; exit 1; }

usage() {
    cat <<EOF
Usage: bash uninstall.sh [OPTIONS]

Safely uninstall AsirOS ADE without removing user accounts, personal files,
other desktop environments, shared libraries, SSH, or network configuration.

Options:
  --help, -h       Show this help message and exit
  --dry-run        Print removal plan without modifying the system
  --purge-config   Also remove invoking user's ADE-only XDG config/cache dirs
                   (~/.config/asiros, ~/.local/share/asiros, ~/.cache/asiros,
                   ~/.local/state/asiros). Never touches personal files.
  --yes, -y        Non-interactive confirmation
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h)      usage; exit 0 ;;
        --dry-run)      DRY_RUN="true"; shift ;;
        --purge-config) PURGE_CONFIG="true"; shift ;;
        --yes|-y)       ASSUME_YES="true"; shift ;;
        *)              usage >&2; die "Unsupported option: $1" ;;
    esac
done

# Collect ONLY ADE-owned standalone packages (never touch asir-base on full AsirOS ISO).
mapfile -t INSTALLED_ADE_PKGS < <(dpkg-query -W -f='${Status}\t${Package}\n' 'asiros-*' 2>/dev/null \
    | awk '$1 == "install" && $2 == "ok" && $3 == "installed" && $4 != "asiros-desktop" { print $4 }' | sort -u)

MANIFEST_REPO_FILES=()
RESTORE_TARGET=""
TARGET_CHANGED_BY_ADE="false"
TARGET_SET_BY_ADE=""

if [[ -f "${MANIFEST_FILE}" ]] && command -v python3 >/dev/null 2>&1; then
    mapfile -t MANIFEST_REPO_FILES < <(python3 - "${MANIFEST_FILE}" <<'PYEOF'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
for p in data.get("repo_files", []):
    if p.startswith("/etc/apt/sources.list.d/asiros-ade") or p.startswith("/usr/share/keyrings/asiros-ade"):
        print(p)
PYEOF
)
    TARGET_CHANGED_BY_ADE="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print("true" if d.get("boot_target",{}).get("changed_by_ade") else "false")' "${MANIFEST_FILE}")"
    RESTORE_TARGET="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("boot_target",{}).get("previous_default",""))' "${MANIFEST_FILE}")"
    TARGET_SET_BY_ADE="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("boot_target",{}).get("set_to",""))' "${MANIFEST_FILE}")"
fi

cat <<EOF
AsirOS ADE Safe Uninstallation Plan
  - ADE packages to remove (${#INSTALLED_ADE_PKGS[@]}): ${INSTALLED_ADE_PKGS[*]:-none}
  - ADE repo/keyring files  : ${MANIFEST_REPO_FILES[*]:-none}
  - Shared dependencies     : PRESERVED (apt autoremove is NEVER run)
  - User accounts & /home/* : PRESERVED (never modified or deleted)
  - Other desktops / SSH    : PRESERVED
  - ADE user preferences    : $(if [[ "${PURGE_CONFIG}" == "true" ]]; then printf 'PURGE invoking user ADE-only XDG dirs (--purge-config)'; else printf 'RETAINED (for easy future reinstall)'; fi)
EOF

if [[ "${DRY_RUN}" == "true" ]]; then
    ok "Dry-run completed. No files or packages were removed."
    exit 0
fi

SUDO=""
if [[ "$(id -u)" -ne 0 ]]; then
    if command -v sudo >/dev/null 2>&1; then
        SUDO="sudo"
    else
        die "Root or sudo privileges required."
    fi
fi

if [[ "${ASSUME_YES}" != "true" ]]; then
    [[ -t 0 ]] || die "Interactive confirmation required (or pass --yes)."
    printf 'Proceed with safely removing AsirOS ADE? [y/N]: '
    read -r reply
    [[ "${reply}" =~ ^[Yy]([Ee][Ss])?$ ]] || die "Uninstallation cancelled by user."
fi

if (( ${#INSTALLED_ADE_PKGS[@]} > 0 )); then
    info "Removing ADE-owned packages (leaving shared dependencies untouched)..."
    ${SUDO} env DEBIAN_FRONTEND=noninteractive apt-get remove -y "${INSTALLED_ADE_PKGS[@]}"
else
    info "No standalone asiros-* packages found to remove."
fi

# Remove ADE-owned session registration if any stray copy remains.
if [[ -f /usr/share/wayland-sessions/asiros-ade.desktop ]]; then
    ${SUDO} rm -f /usr/share/wayland-sessions/asiros-ade.desktop
fi

# Remove ADE-owned APT repository config/keyring recorded in manifest.
for rf in "${MANIFEST_REPO_FILES[@]}"; do
    if [[ -f "${rf}" ]]; then
        ${SUDO} rm -f "${rf}"
        info "Removed ADE repository artifact: ${rf}"
    fi
done

# Restore default boot target ONLY if install.sh changed it AND user has not changed it since.
if [[ "${TARGET_CHANGED_BY_ADE}" == "true" && -n "${RESTORE_TARGET}" && "${RESTORE_TARGET}" != "unknown" ]]; then
    cur_target="$(systemctl get-default 2>/dev/null || true)"
    if [[ "${cur_target}" == "${TARGET_SET_BY_ADE}" ]]; then
        ${SUDO} systemctl set-default "${RESTORE_TARGET}"
        ok "Restored installer-managed boot target to '${RESTORE_TARGET}'."
    else
        info "Default boot target was changed after ADE install ('${cur_target}'); leaving user choice intact."
    fi
fi

# Remove manifest directory once cleanup succeeds.
if [[ -f "${MANIFEST_FILE}" ]]; then
    ${SUDO} rm -f "${MANIFEST_FILE}"
    ${SUDO} rmdir --ignore-fail-on-non-empty /var/lib/asiros-ade 2>/dev/null || true
fi

# Optional explicit purge of ADE-only XDG directories for the invoking user.
if [[ "${PURGE_CONFIG}" == "true" ]]; then
    TARGET_HOME="${HOME:-}"
    if [[ -n "${SUDO_USER:-}" ]]; then
        TARGET_HOME="$(getent passwd "${SUDO_USER}" | cut -d: -f6 || printf '%s' "${TARGET_HOME}")"
    fi
    if [[ -n "${TARGET_HOME}" && -d "${TARGET_HOME}" && "${TARGET_HOME}" != "/" ]]; then
        cfg_base="${XDG_CONFIG_HOME:-${TARGET_HOME}/.config}"
        data_base="${XDG_DATA_HOME:-${TARGET_HOME}/.local/share}"
        cache_base="${XDG_CACHE_HOME:-${TARGET_HOME}/.cache}"
        state_base="${XDG_STATE_HOME:-${TARGET_HOME}/.local/state}"
        for ade_dir in "${cfg_base}/asiros" "${data_base}/asiros" "${cache_base}/asiros" "${state_base}/asiros"; do
            if [[ -d "${ade_dir}" ]]; then
                rm -rf -- "${ade_dir}"
                info "Purged ADE preference directory: ${ade_dir}"
            fi
        done
    else
        warn "Could not resolve invoking user's home directory safely; skipped --purge-config."
    fi
fi

ok "AsirOS ADE uninstalled safely. All user accounts, personal files, SSH, network settings, and other desktop environments were preserved."
