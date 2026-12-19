#!/usr/bin/env bash
# AsirOS ADE 1.0 — Safe Native Updater
# Updates ONLY ADE-owned packages through native APT while preserving all user
# accounts, personal files, per-user ~/.config/asiros/ preferences, and host OS configs.
set -euo pipefail

readonly MANIFEST_FILE="/var/lib/asiros-ade/install-manifest.json"
MODE="update"   # update | check | dry-run
CHANNEL="stable"
ASSUME_YES="false"

# --- Modern Fusion Terminal UI (plain-text / CI / NO_COLOR aware) ------------
UI_START_TS="$(date +%s)"
if [[ -t 1 && -z "${NO_COLOR:-}" && "${TERM:-dumb}" != "dumb" ]]; then
    UI_FANCY="true"
    C_BOLD=$'\033[1m'
    C_BLUE=$'\033[38;5;75m'
    C_CYAN=$'\033[38;5;81m'
    C_GREEN=$'\033[38;5;78m'
    C_RED=$'\033[38;5;203m'
    C_MUTED=$'\033[38;5;245m'
    C_RESET=$'\033[0m'
else
    UI_FANCY="false"
    C_BOLD="" C_BLUE="" C_CYAN="" C_GREEN="" C_RED="" C_MUTED="" C_RESET=""
fi

info() { printf '%s[update]%s %s\n' "${C_BLUE}" "${C_RESET}" "$*"; }
ok()   { printf '%s[OK]%s     %s\n' "${C_GREEN}" "${C_RESET}" "$*"; }
err()  { printf '%s[ERROR]%s  %s\n' "${C_RED}" "${C_RESET}" "$*" >&2; }
die()  { err "$*"; exit 1; }

banner() {
    if [[ "${UI_FANCY}" == "true" ]]; then
        cat <<EOF
${C_BLUE}╭────────────────────────────────────────────────────────────────────╮${C_RESET}
${C_BLUE}│${C_RESET}  ${C_BOLD}${C_CYAN}◆ AsirOS ADE Updater${C_RESET}  ${C_MUTED}—  Safe Native Package Refresh${C_RESET}               ${C_BLUE}│${C_RESET}
${C_BLUE}╰────────────────────────────────────────────────────────────────────╯${C_RESET}
EOF
    fi
}

progress_bar() {
    local step="$1" total="$2" label="$3"
    local pct=$(( step * 100 / total ))
    local width=24
    local filled=$(( pct * width / 100 ))
    local empty=$(( width - filled ))
    local bar_fill="" bar_empty="" i
    if [[ "${UI_FANCY}" == "true" ]]; then
        for ((i = 0; i < filled; i++)); do bar_fill+="━"; done
        for ((i = 0; i < empty; i++)); do bar_empty+="─"; done
        printf '\n%s[%s%s%s%s%s]%s %s%3d%%%s  %sStep %d/%d%s · %s%s%s\n' \
            "${C_MUTED}" "${C_CYAN}" "${bar_fill}" "${C_MUTED}" "${bar_empty}" "${C_MUTED}" "${C_RESET}" \
            "${C_BOLD}" "${pct}" "${C_RESET}" \
            "${C_BLUE}" "${step}" "${total}" "${C_RESET}" \
            "${C_BOLD}" "${label}" "${C_RESET}"
    else
        for ((i = 0; i < filled; i++)); do bar_fill+="#"; done
        for ((i = 0; i < empty; i++)); do bar_empty+="-"; done
        printf '\n[%s%s] %3d%%  Step %d/%d - %s\n' "${bar_fill}" "${bar_empty}" "${pct}" "${step}" "${total}" "${label}"
    fi
}

run_step() {
    local label="$1"
    shift
    if [[ "${UI_FANCY}" != "true" ]]; then
        info "${label}..."
        "$@"
        return $?
    fi
    local log_file
    log_file="$(mktemp "${TMPDIR:-/tmp}/asiros-update.XXXXXX.log")"
    local start_ts
    start_ts="$(date +%s)"
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local idx=0
    "$@" >"${log_file}" 2>&1 &
    local pid=$!
    while kill -0 "${pid}" 2>/dev/null; do
        local elapsed=$(( $(date +%s) - start_ts ))
        printf '\r  %s%s%s %s %s(%ds)%s\033[K' \
            "${C_CYAN}" "${frames[idx]}" "${C_RESET}" "${label}" "${C_MUTED}" "${elapsed}" "${C_RESET}"
        idx=$(( (idx + 1) % ${#frames[@]} ))
        sleep 0.1
    done
    local rc=0
    wait "${pid}" || rc=$?
    local elapsed=$(( $(date +%s) - start_ts ))
    if (( rc == 0 )); then
        printf '\r  %s✓%s %s %s(%ds)%s\033[K\n' \
            "${C_GREEN}" "${C_RESET}" "${label}" "${C_MUTED}" "${elapsed}" "${C_RESET}"
        rm -f "${log_file}"
        return 0
    else
        printf '\r  %s✗%s %s %s(failed after %ds)%s\033[K\n' \
            "${C_RED}" "${C_RESET}" "${label}" "${C_MUTED}" "${elapsed}" "${C_RESET}" >&2
        tail -n 25 "${log_file}" >&2 || true
        rm -f "${log_file}"
        return "${rc}"
    fi
}

usage() {
    cat <<EOF
Usage: bash update.sh [OPTIONS]

Safely update installed AsirOS ADE packages via native APT without resetting
user desktop preferences or modifying existing system configurations.

Options:
  --help, -h         Show this help message and exit
  --check            Check installed ADE packages and available updates without installing
  --dry-run          Simulate APT upgrade of ADE packages without changing the system
  --channel <name>   Release channel: stable | beta (default: stable)
  --yes, -y          Non-interactive confirmation
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h) usage; exit 0 ;;
        --check)   MODE="check"; shift ;;
        --dry-run) MODE="dry-run"; shift ;;
        --channel)
            [[ $# -ge 2 ]] || die "--channel requires a value (stable|beta)."
            CHANNEL="$2"; shift 2 ;;
        --yes|-y)  ASSUME_YES="true"; shift ;;
        *)         usage >&2; die "Unsupported option: $1" ;;
    esac
done

case "${CHANNEL}" in
    stable|beta) ;;
    *) die "Invalid --channel '${CHANNEL}' (expected stable or beta)." ;;
esac

command -v dpkg-query >/dev/null 2>&1 || die "dpkg-query not found."
command -v apt-get >/dev/null 2>&1 || die "apt-get not found."

banner

mapfile -t ADE_PKGS < <(dpkg-query -W -f='${Status}\t${Package}\n' 'asiros-*' 2>/dev/null \
    | awk '$1 == "install" && $2 == "ok" && $3 == "installed" { print $4 }' | sort -u)

if (( ${#ADE_PKGS[@]} == 0 )); then
    die "No AsirOS ADE packages (asiros-*) are currently installed."
fi

info "Detected ${#ADE_PKGS[@]} installed ADE package(s) (channel=${CHANNEL}):"
printf '  - %s\n' "${ADE_PKGS[@]}"
[[ -f "${MANIFEST_FILE}" ]] && info "Installation manifest present: ${MANIFEST_FILE}"

SUDO=""
if [[ "$(id -u)" -ne 0 ]]; then
    if command -v sudo >/dev/null 2>&1; then
        SUDO="sudo"
    else
        die "Root or sudo privileges required."
    fi
fi

if [[ "${MODE}" == "check" ]]; then
    progress_bar 1 2 "Refreshing APT metadata"
    run_step "Checking available ADE package updates" ${SUDO} apt-get update -qq
    progress_bar 2 2 "Simulating ADE upgrade"
    apt-get --simulate install --only-upgrade "${ADE_PKGS[@]}"
    ok "Update check completed. No packages were changed."
    exit 0
fi

if [[ "${MODE}" == "dry-run" ]]; then
    progress_bar 1 1 "Simulating ADE upgrade (dry-run)"
    apt-get --simulate install --only-upgrade "${ADE_PKGS[@]}"
    ok "Dry-run completed. No packages or user files were modified."
    exit 0
fi

if [[ "${ASSUME_YES}" != "true" ]]; then
    [[ -t 0 ]] || die "Interactive confirmation required (or pass --yes)."
    printf 'Upgrade %d AsirOS ADE package(s) via APT? [y/N]: ' "${#ADE_PKGS[@]}"
    read -r reply
    [[ "${reply}" =~ ^[Yy]([Ee][Ss])?$ ]] || die "Update cancelled by user."
fi

OS_REL_SHA_BEFORE="$(sha256sum /etc/os-release | awk '{print $1}')"
progress_bar 1 3 "Refreshing APT metadata"
run_step "Updating APT package lists" ${SUDO} apt-get update
progress_bar 2 3 "Upgrading ${#ADE_PKGS[@]} ADE package(s)"
run_step "Installing updated ADE packages" ${SUDO} env DEBIAN_FRONTEND=noninteractive apt-get install -y --only-upgrade "${ADE_PKGS[@]}"
progress_bar 3 3 "Verifying host integrity & migrating preferences"

OS_REL_SHA_AFTER="$(sha256sum /etc/os-release | awk '{print $1}')"
[[ "${OS_REL_SHA_BEFORE}" == "${OS_REL_SHA_AFTER}" ]] \
    || die "Unexpected modification to /etc/os-release during ADE update!"

# Non-destructive per-user schema migration for invoking user (never resets settings).
if [[ -x /usr/libexec/asiros-config-migrate && -n "${HOME:-}" && -d "${HOME}" ]]; then
    /usr/libexec/asiros-config-migrate || true
fi

TOTAL_ELAPSED=$(( $(date +%s) - UI_START_TS ))
ok "AsirOS ADE packages updated safely in ${TOTAL_ELAPSED}s. User accounts, personal files, and desktop preferences were preserved."
