#!/usr/bin/env bash
# AsirOS 1.0 — In-guest runtime acceptance checks (Phase 2 + Phase 3 security foundation).
# Runs INSIDE a booted AsirOS system as root (sudo). Prints one line per check:
#   CHECK PASS <name>
#   CHECK FAIL <name> <detail>
#   CHECK SKIP <name> <reason>
# and finishes with: ASIROS_RUNTIME_RESULT pass=N fail=N skip=N
# Driven over the serial console by tests/smoke/qemu-runtime-checks.py; also usable by hand:
#   sudo bash guest-runtime-checks.sh
set -uo pipefail

PASS=0
FAIL=0
SKIP=0

pass() { PASS=$((PASS + 1)); printf 'CHECK PASS %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'CHECK FAIL %s %s\n' "$1" "${2:-}"; }
skip() { SKIP=$((SKIP + 1)); printf 'CHECK SKIP %s %s\n' "$1" "${2:-}"; }

if [[ "${EUID}" -ne 0 ]]; then
    echo "guest-runtime-checks.sh must run as root (use sudo)." >&2
    exit 2
fi

# --- OS identity (Phase 2) ---
# shellcheck disable=SC1091
if . /etc/os-release 2>/dev/null && [[ "${ID:-}" == "asiros" && "${VERSION_ID:-}" == "1.0" && "${ID_LIKE:-}" == "ubuntu debian" ]]; then
    pass os-release
else
    fail os-release "ID=${ID:-?} VERSION_ID=${VERSION_ID:-?} ID_LIKE=${ID_LIKE:-?}"
fi

if dpkg --audit >/dev/null 2>&1 && [[ -z "$(dpkg --audit 2>&1)" ]]; then
    pass dpkg-audit
else
    fail dpkg-audit "$(dpkg --audit 2>&1 | head -n 1)"
fi

for pkg in asir-base asir-branding; do
    if [[ "$(dpkg-query -W -f='${db:Status-Status}' "${pkg}" 2>/dev/null)" == "installed" ]]; then
        pass "pkg-${pkg}"
    else
        fail "pkg-${pkg}" "not installed"
    fi
done

# --- systemd health ---
for unit in systemd-resolved.service NetworkManager.service nftables.service apparmor.service; do
    state="$(systemctl is-active "${unit}" 2>/dev/null)"
    if [[ "${state}" == "active" ]]; then
        pass "unit-${unit}"
    else
        fail "unit-${unit}" "state=${state:-unknown}"
    fi
done

failed_units="$(systemctl list-units --state=failed --no-legend --plain 2>/dev/null | awk '{print $1}' | paste -sd, -)"
if [[ -z "${failed_units}" ]]; then
    pass no-failed-units
else
    fail no-failed-units "${failed_units}"
fi

# --- Firewall: default-deny inbound (Phase 3) ---
# Capture before matching: with pipefail, 'cmd | grep -q' fails when grep exits early (SIGPIPE).
nft_input="$(nft list chain inet asiros_filter input 2>/dev/null)"
if [[ "${nft_input}" == *"policy drop;"* ]]; then
    pass nft-default-deny-input
else
    fail nft-default-deny-input "inet asiros_filter input chain missing or not policy drop"
fi

# --- AppArmor enforcing (Phase 3) ---
if command -v aa-status >/dev/null 2>&1; then
    if aa-status --enabled 2>/dev/null; then
        pass apparmor-enabled
        enforce_count="$(aa-status --enforced 2>/dev/null || echo 0)"
        if [[ "${enforce_count}" =~ ^[0-9]+$ ]] && (( enforce_count > 0 )); then
            pass "apparmor-enforcing(${enforce_count})"
        else
            fail apparmor-enforcing "no profiles in enforce mode"
        fi
        aa_out="$(aa-status 2>/dev/null)"
        if grep -qw 'asiros-firstboot' <<< "${aa_out}"; then
            pass apparmor-asiros-firstboot-loaded
        else
            fail apparmor-asiros-firstboot-loaded "profile not loaded"
        fi
    else
        fail apparmor-enabled "aa-status --enabled returned non-zero"
    fi
else
    fail apparmor-enabled "aa-status not installed"
fi

# --- sysctl hardening matches the shipped profile (Phase 3) ---
SYSCTL_CONF=/etc/sysctl.d/99-zz-asiros-hardening.conf
if [[ -r "${SYSCTL_CONF}" ]]; then
    mismatches=()
    while IFS='=' read -r key value; do
        key="$(echo "${key}" | tr -d '[:space:]')"
        value="$(echo "${value}" | tr -d '[:space:]')"
        [[ -z "${key}" || "${key}" == \#* ]] && continue
        actual="$(sysctl -n "${key}" 2>/dev/null | tr -d '[:space:]')"
        if [[ "${actual}" != "${value}" ]]; then
            mismatches+=("${key}=${actual:-missing}(want ${value})")
        fi
    done < "${SYSCTL_CONF}"
    if (( ${#mismatches[@]} == 0 )); then
        pass sysctl-hardening
    else
        fail sysctl-hardening "$(IFS=,; echo "${mismatches[*]}")"
    fi
else
    fail sysctl-hardening "${SYSCTL_CONF} missing"
fi

# --- DNS: systemd-resolved stub ---
if [[ "$(readlink /etc/resolv.conf)" == *"/run/systemd/resolve/stub-resolv.conf" ]]; then
    pass resolv-conf-stub
else
    fail resolv-conf-stub "/etc/resolv.conf -> $(readlink /etc/resolv.conf || echo 'not a symlink')"
fi

# --- APT works against the network (Phase 2: apt update with networking active) ---
# 300 s: the live session's user-mode network fetches ~6 MB of Translation indexes at ~100 kB/s;
# 120 s cut the update off mid-download on a healthy system.
if timeout 300 apt-get update -o Acquire::Retries=2 >/tmp/asiros-apt-update.log 2>&1; then
    if grep -qE '^(W|E):' /tmp/asiros-apt-update.log; then
        fail apt-update "$(grep -E '^(W|E):' /tmp/asiros-apt-update.log | head -n 1)"
    else
        pass apt-update
    fi
else
    fail apt-update "$(tail -n 1 /tmp/asiros-apt-update.log)"
fi

# --- Unattended security upgrades target the real Ubuntu origin (Phase 3) ---
if command -v unattended-upgrade >/dev/null 2>&1; then
    apt_cfg="$(apt-config dump 2>/dev/null)"
    if grep -q 'Unattended-Upgrade::Origins-Pattern.*origin=Ubuntu,archive=[a-z]*-security' <<< "${apt_cfg}"; then
        pass unattended-upgrades-origin
    else
        fail unattended-upgrades-origin "no explicit Ubuntu -security origin; \${distro_id} resolves to AsirOS and matches nothing"
    fi
else
    skip unattended-upgrades-origin "unattended-upgrades not installed in this profile"
fi

printf 'ASIROS_RUNTIME_RESULT pass=%d fail=%d skip=%d\n' "${PASS}" "${FAIL}" "${SKIP}"
(( FAIL == 0 ))
