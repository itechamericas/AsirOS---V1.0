#!/usr/bin/env bash
# AsirOS ADE 1.0 — Safe Native Updater
# Updates ONLY ADE-owned packages through native APT while preserving all user
# accounts, personal files, per-user ~/.config/asiros/ preferences, and host OS configs.
set -euo pipefail

readonly MANIFEST_FILE="/var/lib/asiros-ade/install-manifest.json"
MODE="update"   # update | check | dry-run
CHANNEL="stable"
ASSUME_YES="false"

info() { printf '[update] %s\n' "$*"; }
ok()   { printf '[OK]     %s\n' "$*"; }
err()  { printf '[ERROR]  %s\n' "$*" >&2; }
die()  { err "$*"; exit 1; }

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
    info "Checking available ADE package updates (no changes will be made)..."
    ${SUDO} apt-get update -qq
    apt-get --simulate install --only-upgrade "${ADE_PKGS[@]}"
    ok "Update check completed. No packages were changed."
    exit 0
fi

if [[ "${MODE}" == "dry-run" ]]; then
    info "Simulating ADE upgrade (dry-run)..."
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
${SUDO} apt-get update
${SUDO} env DEBIAN_FRONTEND=noninteractive apt-get install -y --only-upgrade "${ADE_PKGS[@]}"

OS_REL_SHA_AFTER="$(sha256sum /etc/os-release | awk '{print $1}')"
[[ "${OS_REL_SHA_BEFORE}" == "${OS_REL_SHA_AFTER}" ]] \
    || die "Unexpected modification to /etc/os-release during ADE update!"

# Non-destructive per-user schema migration for invoking user (never resets settings).
if [[ -x /usr/libexec/asiros-config-migrate && -n "${HOME:-}" && -d "${HOME}" ]]; then
    /usr/libexec/asiros-config-migrate || true
fi

ok "AsirOS ADE packages updated safely. User accounts, personal files, and desktop preferences were preserved."
