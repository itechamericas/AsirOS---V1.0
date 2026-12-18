#!/usr/bin/env bash
# AsirOS ADE 1.0 — Automated Cross-Distro Matrix, Signature & Data-Preservation Test Suite
# Runs safely on Linux (CI containers or build VM) without modifying the host system.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUILD_ROOT="${ASIROS_BUILD_ROOT:-/var/lib/asiros-build}"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/asiros-ade-test.XXXXXX")"
trap 'rm -rf "${WORK_DIR}"' EXIT

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); printf '[PASS] %s\n' "$*"; }
fail() { FAIL=$((FAIL + 1)); printf '[FAIL] %s\n' "$*" >&2; }

# --- 1. Cross-distro & architecture compatibility matrix ----------------------
test_os_case() {
    local label="$1"
    local expect="$2"     # pass | fail
    local arch="$3"
    local content="$4"
    local f="${WORK_DIR}/os-release.${PASS}.${FAIL}"
    printf '%s\n' "${content}" > "${f}"

    if bash "${REPO_ROOT}/install.sh" --check --os-release "${f}" --arch-override "${arch}" >/dev/null 2>&1; then
        if [[ "${expect}" == "pass" ]]; then
            pass "OS matrix accepted: ${label}"
        else
            fail "OS matrix unexpectedly accepted unsupported target: ${label}"
        fi
    else
        if [[ "${expect}" == "fail" ]]; then
            pass "OS matrix safely rejected: ${label}"
        else
            fail "OS matrix unexpectedly rejected supported target: ${label}"
        fi
    fi
}

test_os_case "Ubuntu 26.04 LTS (resolute, amd64)" pass amd64 \
    'ID=ubuntu
VERSION_ID="26.04"
VERSION_CODENAME=resolute
PRETTY_NAME="Ubuntu 26.04 LTS"'

test_os_case "Ubuntu 24.04 LTS (noble, amd64)" pass amd64 \
    'ID=ubuntu
VERSION_ID="24.04"
VERSION_CODENAME=noble
PRETTY_NAME="Ubuntu 24.04.1 LTS"'

test_os_case "Debian 13 (trixie, amd64)" pass amd64 \
    'ID=debian
VERSION_ID="13"
VERSION_CODENAME=trixie
PRETTY_NAME="Debian GNU/Linux 13 (trixie)"'

test_os_case "Linux Mint 22 (Ubuntu noble base, amd64)" pass amd64 \
    'ID=linuxmint
VERSION_ID="22"
VERSION_CODENAME=wilma
UBUNTU_CODENAME=noble
PRETTY_NAME="Linux Mint 22"'

test_os_case "LMDE (Debian trixie base, amd64)" pass amd64 \
    'ID=linuxmint
VERSION_ID="7"
VERSION_CODENAME=gigi
PRETTY_NAME="LMDE 7"'

test_os_case "Zorin OS (Ubuntu noble base, amd64)" pass amd64 \
    'ID=zorin
VERSION_ID="18"
UBUNTU_CODENAME=noble
PRETTY_NAME="Zorin OS 18"'

test_os_case "Ubuntu 22.04 LTS (jammy — unsupported)" fail amd64 \
    'ID=ubuntu
VERSION_ID="22.04"
VERSION_CODENAME=jammy
PRETTY_NAME="Ubuntu 22.04 LTS"'

test_os_case "Debian 12 (bookworm — unsupported)" fail amd64 \
    'ID=debian
VERSION_ID="12"
VERSION_CODENAME=bookworm
PRETTY_NAME="Debian GNU/Linux 12 (bookworm)"'

test_os_case "Fedora 41 (non-Debian — unsupported)" fail amd64 \
    'ID=fedora
VERSION_ID=41
PRETTY_NAME="Fedora Linux 41"'

test_os_case "Ubuntu 26.04 LTS on arm64 (unsupported arch)" fail arm64 \
    'ID=ubuntu
VERSION_ID="26.04"
VERSION_CODENAME=resolute
PRETTY_NAME="Ubuntu 26.04 LTS"'

# --- 2. Package payload audit & tampered checksum/signature rejection --------
if [[ -d "${BUILD_ROOT}/debs" && -f "${BUILD_ROOT}/debs/SHA256SUMS" ]]; then
    # Verify standalone ADE .debs NEVER ship OS-replacing files or depend on asir-base.
    bad_pkg=0
    for deb in "${BUILD_ROOT}/debs"/asiros-*.deb; do
        base="$(basename "${deb}")"
        [[ "${base}" == asiros-desktop_* ]] && continue
        if dpkg-deb -c "${deb}" | grep -Eq ' (\./)?(etc/os-release|etc/hostname|etc/ssh/|etc/xdg/kwin|home/)'; then
            fail "Standalone package ${base} ships forbidden OS/user path!"
            bad_pkg=1
        fi
        if dpkg-deb -f "${deb}" Depends | grep -qw 'asir-base'; then
            fail "Standalone package ${base} depends on asir-base!"
            bad_pkg=1
        fi
    done
    (( bad_pkg == 0 )) && pass "All standalone asiros-*.deb packages preserve OS identity & host configs"

    # Dry-run with valid verified local debs must succeed.
    resolute_os="${WORK_DIR}/resolute.os-release"
    printf 'ID=ubuntu\nVERSION_CODENAME=resolute\nPRETTY_NAME="Ubuntu 26.04 LTS"\n' > "${resolute_os}"
    if bash "${REPO_ROOT}/install.sh" --dry-run --os-release "${resolute_os}" --arch-override amd64 \
        --local-debs "${BUILD_ROOT}/debs" --profile standard >/dev/null 2>&1; then
        pass "install.sh --dry-run verified valid local ADE .deb bundle"
    else
        fail "install.sh --dry-run failed on valid local ADE .deb bundle"
    fi

    # Tampered package checksum MUST be rejected.
    tamper_dir="${WORK_DIR}/tampered-debs"
    cp -a "${BUILD_ROOT}/debs" "${tamper_dir}"
    first_deb="$(find "${tamper_dir}" -maxdepth 1 -name 'asiros-ade_*.deb' | head -n 1)"
    printf 'TAMPERED' >> "${first_deb}"
    if bash "${REPO_ROOT}/install.sh" --dry-run --os-release "${resolute_os}" --arch-override amd64 \
        --local-debs "${tamper_dir}" >/dev/null 2>&1; then
        fail "install.sh failed to reject tampered .deb checksum!"
    else
        pass "install.sh rejected tampered .deb checksum"
    fi

    # Tampered GPG signature MUST be rejected.
    sig_dir="${WORK_DIR}/tampered-sig"
    cp -a "${BUILD_ROOT}/debs" "${sig_dir}"
    printf '%s\n' '-----BEGIN PGP SIGNATURE-----' 'INVALID_SIGNATURE_PAYLOAD' '-----END PGP SIGNATURE-----' \
        > "${sig_dir}/SHA256SUMS.asc"
    if [[ -f "${BUILD_ROOT}/repo/asiros-archive-keyring.gpg" ]]; then
        if bash "${REPO_ROOT}/install.sh" --dry-run --os-release "${resolute_os}" --arch-override amd64 \
            --local-debs "${sig_dir}" --keyring "${BUILD_ROOT}/repo/asiros-archive-keyring.gpg" >/dev/null 2>&1; then
            fail "install.sh failed to reject invalid GPG signature!"
        else
            pass "install.sh rejected invalid GPG signature"
        fi
    fi
fi

# --- 3. Multi-user & custom home directory data-preservation verification ----
USER_A="${WORK_DIR}/srv/users/john"
USER_B="${WORK_DIR}/home/maria"
mkdir -p "${USER_A}/Documents" "${USER_A}/.ssh" "${USER_A}/projects/repo/.git" "${USER_A}/.config/gnome-shell"
mkdir -p "${USER_B}/Dokumente" "${USER_B}/.ssh" "${USER_B}/.config"
printf 'john private tax doc\n' > "${USER_A}/Documents/taxes.txt"
printf 'john ssh key\n' > "${USER_A}/.ssh/id_ed25519"
chmod 0600 "${USER_A}/.ssh/id_ed25519"
printf '[gnome]\ntheme=Yaru\n' > "${USER_A}/.config/gnome-shell/state.ini"
printf 'maria German docs\n' > "${USER_B}/Dokumente/bericht.txt"
printf '[General]\nColorScheme=Breeze\n' > "${USER_B}/.config/kdeglobals"

(cd "${WORK_DIR}" && find srv home -type f -print0 | sort -z | xargs -0 sha256sum) > "${WORK_DIR}/before.sha256"
stat -c '%a %n' "${USER_A}/.ssh/id_ed25519" > "${WORK_DIR}/before.mode"

# Simulate first login + customization + repeated login/upgrade for both users independently.
HOME="${USER_A}" XDG_CONFIG_HOME="${USER_A}/.config" python3 "${REPO_ROOT}/desktop/session/asiros-config-migrate"
printf '[Appearance]\nthemeId=sapphire\n' > "${USER_A}/.config/asiros/ade.conf"
HOME="${USER_A}" XDG_CONFIG_HOME="${USER_A}/.config" python3 "${REPO_ROOT}/desktop/session/asiros-config-migrate"

HOME="${USER_B}" XDG_CONFIG_HOME="${USER_B}/.config" python3 "${REPO_ROOT}/desktop/session/asiros-config-migrate"
printf '[Appearance]\nthemeId=pearl\n' > "${USER_B}/.config/asiros/ade.conf"
HOME="${USER_B}" XDG_CONFIG_HOME="${USER_B}/.config" python3 "${REPO_ROOT}/desktop/session/asiros-config-migrate"

# Assert independent per-user configs and zero alteration of any existing file or mode.
if grep -q 'themeId=sapphire' "${USER_A}/.config/asiros/ade.conf" && grep -q 'themeId=pearl' "${USER_B}/.config/asiros/ade.conf"; then
    pass "Multi-user ADE preferences remain isolated across custom & non-English homes"
else
    fail "Multi-user ADE preferences collided or were reset!"
fi

if (cd "${WORK_DIR}" && sha256sum --strict -c before.sha256 >/dev/null 2>&1) && \
   diff -q "${WORK_DIR}/before.mode" <(stat -c '%a %n' "${USER_A}/.ssh/id_ed25519") >/dev/null; then
    pass "All existing user files, SSH key modes, and GNOME/KDE configs preserved byte-for-byte"
else
    fail "Existing user file checksum or SSH permission changed!"
fi

# --- 4. Safe uninstaller dry-run check ---------------------------------------
if bash "${REPO_ROOT}/uninstall.sh" --dry-run >/dev/null 2>&1; then
    pass "uninstall.sh --dry-run succeeded safely"
else
    fail "uninstall.sh --dry-run failed"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
(( FAIL == 0 ))
