#!/usr/bin/env bash
# AsirOS ADE 1.0 — Official Standalone Desktop Environment Installer
# Repository: https://github.com/itechamericas/AsirOS---V1.0 (default branch: main)
#
# Installs Asir Desktop Environment (ADE) natively on supported Debian and Ubuntu
# systems while strictly preserving:
#   - Host operating system identity (/etc/os-release, kernel, hostname, GRUB, repos)
#   - Existing Linux user accounts, UIDs/GIDs, passwords, sudoers, and /home/* data
#   - Existing network backend (NetworkManager / systemd-networkd), SSH, and firewall
#   - Existing desktop environments (GNOME, KDE Plasma, Cinnamon, XFCE, etc.)
#
# Safety & Integrity:
#   - Inspect this script before running it.
#   - Never runs uncontrolled dist-upgrade, never disables GPG verification,
#     never creates predefined accounts, never enables autologin, never auto-reboots.
set -euo pipefail

readonly ADE_VERSION="1.0.0"
readonly REPO_SLUG="itechamericas/AsirOS---V1.0"
readonly REPO_URL="https://github.com/${REPO_SLUG}"
readonly MANIFEST_DIR="/var/lib/asiros-ade"
readonly MANIFEST_FILE="${MANIFEST_DIR}/install-manifest.json"
readonly KEYRING_DEST="/usr/share/keyrings/asiros-ade-archive-keyring.gpg"
readonly APT_SOURCE_DEST="/etc/apt/sources.list.d/asiros-ade.sources"
# Optional pinned release signing key fingerprint (40 uppercase hex chars).
# Set via release packaging or override with ASIROS_SIGNING_KEY_FINGERPRINT.
readonly EXPECTED_KEY_FPR="${ASIROS_SIGNING_KEY_FINGERPRINT:-}"

# --- CLI defaults -------------------------------------------------------------
MODE="install"            # install | check | dry-run
PROFILE="standard"        # core | standard | full
CHANNEL="stable"          # stable | beta
NO_REBOOT="true"          # ADE never auto-reboots; --no-reboot is honored explicitly
KEEP_DM="false"
ASSUME_YES="false"
LOCAL_DEBS_DIR=""
APT_REPO_URI=""
KEYRING_PATH=""
OS_RELEASE_PATH="/etc/os-release"
ARCH_OVERRIDE=""
SOURCE_MODE="auto"        # auto | release | source
SOURCE_REF="main"         # git branch or tag used by --from-source
UPDATE_MODE="false"       # --update: refresh the ADE packages already installed

# --- Modern Fusion Terminal UI (plain-text / CI / NO_COLOR aware) ------------
UI_START_TS="$(date +%s)"
if [[ -t 1 && -z "${NO_COLOR:-}" && "${TERM:-dumb}" != "dumb" ]]; then
    UI_FANCY="true"
    C_BOLD=$'\033[1m'
    C_BLUE=$'\033[38;5;75m'
    C_CYAN=$'\033[38;5;81m'
    C_GREEN=$'\033[38;5;78m'
    C_YELLOW=$'\033[38;5;221m'
    C_RED=$'\033[38;5;203m'
    C_MUTED=$'\033[38;5;245m'
    C_RESET=$'\033[0m'
else
    UI_FANCY="false"
    C_BOLD="" C_BLUE="" C_CYAN="" C_GREEN="" C_YELLOW="" C_RED="" C_MUTED="" C_RESET=""
fi

info()  { printf '%s[INFO]%s  %s\n' "${C_BLUE}" "${C_RESET}" "$*"; }
ok()    { printf '%s[OK]%s    %s\n' "${C_GREEN}" "${C_RESET}" "$*"; }
warn()  { printf '%s[WARN]%s  %s\n' "${C_YELLOW}" "${C_RESET}" "$*" >&2; }
err()   { printf '%s[ERROR]%s %s\n' "${C_RED}" "${C_RESET}" "$*" >&2; }
die()   { err "$*"; exit 1; }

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
    log_file="$(mktemp "${TMPDIR:-/tmp}/asiros-step.XXXXXX.log")"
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

banner() {
    if [[ "${UI_FANCY}" == "true" ]]; then
        cat <<EOF
${C_BLUE}╭────────────────────────────────────────────────────────────────────╮${C_RESET}
${C_BLUE}│${C_RESET}  ${C_BOLD}${C_CYAN}◆ AsirOS ADE ${ADE_VERSION}${C_RESET}  ${C_MUTED}—  Asir Fusion Desktop Environment Installer${C_RESET}     ${C_BLUE}│${C_RESET}
${C_BLUE}├────────────────────────────────────────────────────────────────────┤${C_RESET}
${C_BLUE}│${C_RESET}  ${C_MUTED}Repository${C_RESET} : ${REPO_URL}
${C_BLUE}│${C_RESET}  ${C_MUTED}Guarantee${C_RESET}  : ${C_GREEN}Preserves your OS, users, home data, SSH & apps${C_RESET}
${C_BLUE}╰────────────────────────────────────────────────────────────────────╯${C_RESET}
EOF
    else
        cat <<EOF
======================================================================
  AsirOS ADE ${ADE_VERSION} — Official Standalone Desktop Environment Installer
======================================================================
  Repository : ${REPO_URL}
  Guarantee  : Preserves your OS, user accounts, home data, SSH & apps
EOF
    fi
}

usage() {
    cat <<EOF
Usage: bash install.sh [OPTIONS]

Install AsirOS ADE natively on a supported Debian or Ubuntu-based OS without
reinstalling your operating system or modifying existing user data.

Options:
  --help, -h                Show this help message and exit
  --check                   Inspect OS compatibility, hardware, APT, DM, and exit
  --dry-run                 Show the complete installation plan without changing anything
  --profile <name>          Installation profile: core | standard | full (default: standard)
  --channel <name>          Release channel: stable | beta (default: stable)
  --no-reboot               Do not reboot after installation (default behavior)
  --keep-display-manager    Preserve existing display manager; never install/change DM
  --local-debs <dir>        Install from a verified local .deb directory (with SHA256SUMS)
  --apt-repo <uri>          Configure a signed APT repository (https:// or file://)
  --keyring <file>          GPG keyring used to verify signatures / APT repository
  --from-source             Build the ADE packages on this machine from the source code
                            (default when no signed release is available)
  --release-only            Only install a signed release; never build from source
  --source-ref <ref>        Git branch or tag to build with --from-source (default: main)
  --update                  Update an installed ADE (also on AsirOS) to the latest
                            version; only the ADE packages already installed change
  --yes, -y                 Non-interactive confirmation (for authorized automation/CI)

Package source (when neither --local-debs nor --apt-repo is given):
  1. A signed release from ${REPO_URL}/releases, when one is published and
     its signing keyring is available.
  2. Otherwise the packages are built locally from the source code: the
     installer adds the Debian packaging tools (marked auto-installed, so
     'apt autoremove' can drop them later), builds the .deb files, checks them
     and installs them with APT.

Examples:
  bash install.sh --check
  bash install.sh --update
  bash install.sh --dry-run --profile standard
  bash install.sh --profile full --keep-display-manager --no-reboot
  bash install.sh --local-debs /var/lib/asiros-build/debs --profile standard
EOF
}

# --- Argument parsing ---------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h)
            usage
            exit 0
            ;;
        --check)
            MODE="check"
            shift
            ;;
        --dry-run)
            MODE="dry-run"
            shift
            ;;
        --profile)
            [[ $# -ge 2 ]] || die "--profile requires a value (core|standard|full)."
            PROFILE="$2"
            shift 2
            ;;
        --channel)
            [[ $# -ge 2 ]] || die "--channel requires a value (stable|beta)."
            CHANNEL="$2"
            shift 2
            ;;
        --no-reboot)
            NO_REBOOT="true"
            shift
            ;;
        --keep-display-manager)
            KEEP_DM="true"
            shift
            ;;
        --local-debs)
            [[ $# -ge 2 ]] || die "--local-debs requires a directory path."
            LOCAL_DEBS_DIR="$2"
            shift 2
            ;;
        --apt-repo)
            [[ $# -ge 2 ]] || die "--apt-repo requires an https:// or file:// URI."
            APT_REPO_URI="$2"
            shift 2
            ;;
        --keyring)
            [[ $# -ge 2 ]] || die "--keyring requires a file path."
            KEYRING_PATH="$2"
            shift 2
            ;;
        --os-release)
            [[ $# -ge 2 ]] || die "--os-release requires a file path."
            OS_RELEASE_PATH="$2"
            shift 2
            ;;
        --arch-override)
            [[ $# -ge 2 ]] || die "--arch-override requires an architecture."
            ARCH_OVERRIDE="$2"
            shift 2
            ;;
        --from-source)
            SOURCE_MODE="source"
            shift
            ;;
        --release-only)
            SOURCE_MODE="release"
            shift
            ;;
        --source-ref)
            [[ $# -ge 2 ]] || die "--source-ref requires a branch or tag name."
            SOURCE_REF="$2"
            shift 2
            ;;
        --update)
            UPDATE_MODE="true"
            shift
            ;;
        --yes|-y)
            ASSUME_YES="true"
            shift
            ;;
        *)
            usage >&2
            die "Unsupported option: $1"
            ;;
    esac
done

case "${PROFILE}" in
    core)     META_PACKAGE="asiros-ade-core" ;;
    standard) META_PACKAGE="asiros-ade" ;;
    full)     META_PACKAGE="asiros-ade-full" ;;
    *)        die "Invalid --profile '${PROFILE}'. Supported profiles: core, standard, full." ;;
esac

case "${CHANNEL}" in
    stable|beta) ;;
    *) die "Invalid --channel '${CHANNEL}'. Supported channels: stable, beta." ;;
esac

[[ "${SOURCE_REF}" =~ ^[A-Za-z0-9._/-]+$ && "${SOURCE_REF}" != *..* ]] \
    || die "Invalid --source-ref '${SOURCE_REF}'."

# Restrict test-only overrides strictly to non-mutating modes.
if [[ "${MODE}" == "install" ]]; then
    if [[ "${OS_RELEASE_PATH}" != "/etc/os-release" || -n "${ARCH_OVERRIDE}" ]]; then
        die "--os-release and --arch-override are only permitted with --check or --dry-run."
    fi
fi

# --- 1. Safe /etc/os-release parser & compatibility matrix --------------------
OS_ID=""
OS_VERSION_ID=""
OS_CODENAME=""
OS_UBUNTU_CODENAME=""
OS_ID_LIKE=""
OS_PRETTY_NAME=""
TARGET_FAMILY=""
TARGET_SUITE=""
COMPAT_STATUS="unsupported"
COMPAT_REASON=""

parse_os_release() {
    local file="$1"
    [[ -r "${file}" ]] || die "Cannot read OS metadata file: ${file}"
    local line key val
    while IFS= read -r line || [[ -n "${line}" ]]; do
        [[ -z "${line}" || "${line}" =~ ^[[:space:]]*# ]] && continue
        [[ "${line}" == *=* ]] || continue
        key="${line%%=*}"
        val="${line#*=}"
        val="${val%\"}"
        val="${val#\"}"
        val="${val%\'}"
        val="${val#\'}"
        case "${key}" in
            ID)               OS_ID="${val,,}" ;;
            VERSION_ID)       OS_VERSION_ID="${val}" ;;
            VERSION_CODENAME) OS_CODENAME="${val,,}" ;;
            UBUNTU_CODENAME)  OS_UBUNTU_CODENAME="${val,,}" ;;
            ID_LIKE)          OS_ID_LIKE="${val,,}" ;;
            PRETTY_NAME)      OS_PRETTY_NAME="${val}" ;;
        esac
    done < "${file}"
}

detect_arch() {
    if [[ -n "${ARCH_OVERRIDE}" ]]; then
        printf '%s\n' "${ARCH_OVERRIDE}"
        return
    fi
    if command -v dpkg >/dev/null 2>&1; then
        dpkg --print-architecture
    else
        case "$(uname -m)" in
            x86_64)  printf 'amd64\n' ;;
            aarch64) printf 'arm64\n' ;;
            *)       uname -m ;;
        esac
    fi
}

evaluate_compatibility() {
    local arch="$1"
    if [[ "${arch}" != "amd64" ]]; then
        COMPAT_STATUS="unsupported"
        COMPAT_REASON="CPU architecture '${arch}' is not yet supported (AsirOS ADE 1.0 requires amd64/x86_64)."
        return
    fi

    case "${OS_ID}" in
        ubuntu)
            case "${OS_CODENAME}" in
                resolute)
                    TARGET_FAMILY="ubuntu"; TARGET_SUITE="resolute"; COMPAT_STATUS="supported"
                    COMPAT_REASON="Ubuntu 26.04 LTS (resolute) — primary verified target."
                    ;;
                noble)
                    TARGET_FAMILY="ubuntu"; TARGET_SUITE="noble"; COMPAT_STATUS="supported"
                    COMPAT_REASON="Ubuntu 24.04 LTS (noble) — supported LTS target."
                    ;;
                *)
                    COMPAT_STATUS="unsupported"
                    COMPAT_REASON="Ubuntu release '${OS_CODENAME:-${OS_VERSION_ID}}' is unsupported (requires Ubuntu 24.04 LTS noble or 26.04 LTS resolute)."
                    ;;
            esac
            ;;
        asiros)
            TARGET_FAMILY="ubuntu"; TARGET_SUITE="${OS_UBUNTU_CODENAME:-resolute}"; COMPAT_STATUS="supported"
            COMPAT_REASON="AsirOS native foundation (${TARGET_SUITE})."
            ;;
        debian)
            case "${OS_CODENAME}" in
                trixie)
                    TARGET_FAMILY="debian"; TARGET_SUITE="trixie"; COMPAT_STATUS="supported"
                    COMPAT_REASON="Debian 13 (trixie) — compatible Qt 6.8 + KWin 6 Wayland target."
                    ;;
                *)
                    COMPAT_STATUS="unsupported"
                    COMPAT_REASON="Debian release '${OS_CODENAME:-${OS_VERSION_ID}}' is unsupported (requires Debian 13 trixie for Qt 6.8 and KWin 6 Wayland)."
                    ;;
            esac
            ;;
        linuxmint|zorin|pop|elementary)
            if [[ "${OS_UBUNTU_CODENAME}" == "resolute" || "${OS_UBUNTU_CODENAME}" == "noble" ]]; then
                TARGET_FAMILY="ubuntu"; TARGET_SUITE="${OS_UBUNTU_CODENAME}"; COMPAT_STATUS="supported"
                COMPAT_REASON="${OS_PRETTY_NAME:-${OS_ID}} (Ubuntu ${TARGET_SUITE} base) — mapped to matching Ubuntu suite without mixing Debian repos."
            elif [[ "${OS_ID}" == "linuxmint" && "${OS_CODENAME}" == "gigi" ]]; then
                TARGET_FAMILY="debian"; TARGET_SUITE="trixie"; COMPAT_STATUS="supported"
                COMPAT_REASON="Linux Mint Debian Edition (Debian trixie base) — mapped to Debian trixie suite."
            else
                COMPAT_STATUS="unsupported"
                COMPAT_REASON="${OS_PRETTY_NAME:-${OS_ID}} base ('${OS_UBUNTU_CODENAME:-${OS_CODENAME}}') is too old for Qt 6 / KWin 6 Wayland."
            fi
            ;;
        *)
            COMPAT_STATUS="unsupported"
            COMPAT_REASON="Operating system '${OS_PRETTY_NAME:-${OS_ID:-unknown}}' (ID_LIKE='${OS_ID_LIKE:-none}') is not in the verified Debian/Ubuntu compatibility matrix."
            ;;
    esac
}

# --- 2. Host environment inspection (non-invasive, zero PII logged) ----------
detect_ram_mib() {
    awk '/^MemTotal:/ { printf "%d\n", $2 / 1024; exit }' /proc/meminfo 2>/dev/null || printf '0\n'
}

detect_disk_free_mib() {
    df -Pm / 2>/dev/null | awk 'NR==2 { print $4 }' || printf '0\n'
}

detect_graphics_mode() {
    if compgen -G "/dev/dri/renderD*" >/dev/null 2>&1; then
        printf 'hardware-accelerated (DRM render node present)\n'
    elif compgen -G "/dev/dri/card*" >/dev/null 2>&1; then
        printf 'software-fallback (KMS card without render node)\n'
    else
        printf 'headless-or-no-drm (no /dev/dri device detected)\n'
    fi
}

detect_display_manager() {
    local dm=""
    if [[ -L /etc/systemd/system/display-manager.service ]]; then
        dm="$(basename "$(readlink /etc/systemd/system/display-manager.service)" .service)"
    else
        for candidate in sddm gdm3 gdm lightdm lxdm greetd; do
            if command -v "${candidate}" >/dev/null 2>&1 || [[ -x "/usr/sbin/${candidate}" ]]; then
                dm="${candidate}"
                break
            fi
        done
    fi
    printf '%s\n' "${dm:-none}"
}

detect_existing_sessions() {
    local sessions=()
    local f
    shopt -s nullglob
    for f in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
        sessions+=("$(basename "${f}" .desktop)")
    done
    shopt -u nullglob
    if (( ${#sessions[@]} == 0 )); then
        printf 'none (CLI-only system)\n'
    else
        local IFS=", "
        printf '%s\n' "${sessions[*]}"
    fi
}

detect_network_backend() {
    if command -v systemctl >/dev/null 2>&1; then
        if systemctl is-active --quiet NetworkManager.service 2>/dev/null; then
            printf 'NetworkManager\n'; return
        fi
        if systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
            printf 'systemd-networkd\n'; return
        fi
    fi
    if [[ -f /etc/network/interfaces ]]; then
        printf 'ifupdown\n'
    else
        printf 'unknown\n'
    fi
}

detect_ssh_active() {
    if command -v systemctl >/dev/null 2>&1 && \
       (systemctl is-active --quiet ssh.service 2>/dev/null || systemctl is-active --quiet sshd.service 2>/dev/null); then
        printf 'active (will be preserved)\n'
    elif [[ -f /etc/ssh/sshd_config ]]; then
        printf 'configured (will be preserved)\n'
    else
        printf 'not-installed\n'
    fi
}

count_human_users() {
    awk -F: '$3 >= 1000 && $3 < 65534 && $7 !~ /(nologin|false)$/ { c++ } END { print c + 0 }' /etc/passwd 2>/dev/null || printf '0\n'
}

check_apt_dpkg_health() {
    if ! command -v dpkg >/dev/null 2>&1 || ! command -v apt-get >/dev/null 2>&1; then
        printf 'missing\n'
        return
    fi
    local audit
    audit="$(dpkg --audit 2>/dev/null || true)"
    if [[ -n "${audit}" ]]; then
        printf 'needs-repair\n'
    else
        printf 'healthy\n'
    fi
}

# --- 3. Privilege & confirmation helpers -------------------------------------
SUDO=""
setup_sudo() {
    if [[ "$(id -u)" -eq 0 ]]; then
        SUDO=""
    elif command -v sudo >/dev/null 2>&1; then
        SUDO="sudo"
    else
        die "Root privileges (or sudo) are required to install system packages."
    fi
}

confirm_action() {
    local prompt="$1"
    if [[ "${ASSUME_YES}" == "true" ]]; then
        info "Auto-confirmed (--yes): ${prompt}"
        return 0
    fi
    if [[ ! -t 0 ]]; then
        die "Interactive authorization required for '${prompt}'. Re-run interactively or pass --yes."
    fi
    local reply=""
    printf '%s [y/N]: ' "${prompt}"
    read -r reply
    [[ "${reply}" =~ ^[Yy]([Ee][Ss])?$ ]]
}

# --- 4. Cryptographic verification helpers -----------------------------------
verify_keyring_fingerprint() {
    local keyring="$1"
    [[ -f "${keyring}" ]] || die "Keyring file not found: ${keyring}"
    if [[ -n "${EXPECTED_KEY_FPR}" ]]; then
        command -v gpg >/dev/null 2>&1 || die "gpg is required to verify signing key fingerprints."
        local actual_fpr
        actual_fpr="$(gpg --show-keys --with-colons "${keyring}" 2>/dev/null | awk -F: '/^fpr:/ {print $10; exit}')"
        [[ "${actual_fpr}" == "${EXPECTED_KEY_FPR}" ]] \
            || die "Signing key fingerprint mismatch! Expected ${EXPECTED_KEY_FPR}, got ${actual_fpr:-none}."
        ok "Verified GPG signing key fingerprint: ${actual_fpr}"
    fi
}

verify_local_debs_dir() {
    local dir="$1"
    [[ -d "${dir}" ]] || die "Local .deb directory does not exist: ${dir}"
    [[ -f "${dir}/SHA256SUMS" ]] || die "Missing SHA256SUMS in ${dir}. Refusing to install unverified packages."

    if [[ -f "${dir}/SHA256SUMS.asc" ]]; then
        local keyring="${KEYRING_PATH:-${dir}/asiros-archive-keyring.gpg}"
        [[ -f "${keyring}" ]] || die "Found SHA256SUMS.asc in ${dir}, but no GPG keyring provided (--keyring)."
        verify_keyring_fingerprint "${keyring}"
        command -v gpgv >/dev/null 2>&1 || die "gpgv is required to verify release signatures."
        gpgv --keyring "${keyring}" "${dir}/SHA256SUMS.asc" "${dir}/SHA256SUMS" \
            || die "GPG signature verification FAILED for ${dir}/SHA256SUMS.asc."
        ok "Verified detached GPG signature on SHA256SUMS."
    elif [[ -n "${EXPECTED_KEY_FPR}" ]]; then
        die "ASIROS_SIGNING_KEY_FINGERPRINT is set, but ${dir}/SHA256SUMS.asc is missing."
    fi

    (cd "${dir}" && sha256sum --strict -c SHA256SUMS >/dev/null) \
        || die "SHA-256 checksum verification FAILED in ${dir}. Refusing to install."
    ok "Verified SHA-256 checksums for all packages in ${dir}."
}

configure_signed_apt_repo() {
    local uri="$1"
    local keyring="$2"
    case "${uri}" in
        https://*|file://*) ;;
        *) die "Refusing insecure APT repository URI '${uri}'. Only https:// or local file:// URIs are allowed." ;;
    esac
    [[ -n "${keyring}" && -f "${keyring}" ]] \
        || die "A valid GPG keyring (--keyring) is required when configuring an APT repository. Signature verification is never disabled."
    verify_keyring_fingerprint "${keyring}"

    ${SUDO} install -Dm0644 "${keyring}" "${KEYRING_DEST}"
    local suite="${TARGET_SUITE}"
    if [[ "${uri}" == file://* && -d "${uri#file://}/dists/dawn" && ! -d "${uri#file://}/dists/${suite}" ]]; then
        suite="dawn"
    fi

    local tmp_src
    tmp_src="$(mktemp)"
    cat > "${tmp_src}" <<EOF
# AsirOS ADE ${ADE_VERSION} signed APT repository (${CHANNEL} channel)
Types: deb
URIs: ${uri}
Suites: ${suite}
Components: main
Signed-By: ${KEYRING_DEST}
EOF
    ${SUDO} install -Dm0644 "${tmp_src}" "${APT_SOURCE_DEST}"
    rm -f "${tmp_src}"
    ok "Configured signed APT repository (${APT_SOURCE_DEST}) with dedicated keyring (${KEYRING_DEST})."
}

release_bundle_name() {
    printf 'asiros-ade-%s-%s-amd64.tar.gz\n' "${CHANNEL}" "${TARGET_SUITE}"
}

release_bundle_url() {
    local bundle_name
    bundle_name="$(release_bundle_name)"
    if [[ "${CHANNEL}" == "stable" ]]; then
        printf '%s/releases/latest/download/%s\n' "${REPO_URL}" "${bundle_name}"
    else
        printf '%s/releases/download/v%s-beta/%s\n' "${REPO_URL}" "${ADE_VERSION}" "${bundle_name}"
    fi
}

# Prints the final HTTP status of a HEAD request (redirects followed), or 000 when
# the server cannot be reached. -f is deliberately not used: with -f curl exits
# non-zero on 404 after already printing the code, which produced "404000".
probe_url() {
    local code
    code="$(curl --proto '=https' --tlsv1.2 -sSL -o /dev/null -w '%{http_code}' -I "$1" 2>/dev/null)" || true
    [[ "${code}" =~ ^[0-9]{3}$ ]] || code="000"
    printf '%s\n' "${code}"
}

# Decide where the packages come from before anything is confirmed or changed:
#   local   --local-debs directory
#   apt     --apt-repo signed repository
#   release signed GitHub release bundle (published and keyring available)
#   source  build the .debs on this machine from the source code
PKG_SOURCE=""
PKG_SOURCE_DESC=""
RELEASE_UNAVAILABLE_REASON=""
resolve_package_source() {
    if [[ -n "${LOCAL_DEBS_DIR}" ]]; then
        PKG_SOURCE="local"; PKG_SOURCE_DESC="Local packages in ${LOCAL_DEBS_DIR}"; return
    fi
    if [[ -n "${APT_REPO_URI}" ]]; then
        PKG_SOURCE="apt"; PKG_SOURCE_DESC="Signed APT repository ${APT_REPO_URI}"; return
    fi

    if [[ "${SOURCE_MODE}" != "source" ]]; then
        local keyring="${KEYRING_PATH:-${KEYRING_DEST}}"
        if ! command -v curl >/dev/null 2>&1; then
            RELEASE_UNAVAILABLE_REASON="curl is not installed"
        else
            local url code
            url="$(release_bundle_url)"
            info "Checking ${REPO_URL}/releases for $(release_bundle_name)..."
            code="$(probe_url "${url}")"
            if [[ "${code}" == "000" ]]; then
                RELEASE_UNAVAILABLE_REASON="github.com could not be reached"
            elif [[ "${code}" != "200" ]]; then
                RELEASE_UNAVAILABLE_REASON="no signed release has been published yet (HTTP ${code})"
            elif [[ ! -f "${keyring}" ]]; then
                RELEASE_UNAVAILABLE_REASON="the release signing keyring is not installed (${keyring}); pass --keyring"
            fi
        fi
        if [[ -z "${RELEASE_UNAVAILABLE_REASON}" ]]; then
            PKG_SOURCE="release"; PKG_SOURCE_DESC="Signed GitHub release ($(release_bundle_name))"; return
        fi
        if [[ "${SOURCE_MODE}" == "release" ]]; then
            err "Cannot install from a release: ${RELEASE_UNAVAILABLE_REASON}."
            err "Drop --release-only to build the packages from source instead. No changes were made."
            exit 2
        fi
        info "Release not used: ${RELEASE_UNAVAILABLE_REASON}. The packages will be built from source."
    fi
    PKG_SOURCE="source"
    if [[ -n "$(local_source_tree)" ]]; then
        PKG_SOURCE_DESC="Build from source in $(local_source_tree)"
    else
        PKG_SOURCE_DESC="Build from source (${REPO_URL}, ref '${SOURCE_REF}')"
    fi
}

# --update: fetch or build the latest ADE packages and reinstall the ADE packages that are
# already installed. Users, /home, the display manager, the boot target, /etc/os-release and
# the install manifest are not touched. --reinstall also replaces packages whose version number
# did not change (development builds keep 1.0.0~alpha1).
run_update() {
    local installed=() deb pkg update_debs=()
    local -A is_installed=()
    mapfile -t installed < <(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'asiros-*' 'asir-*' 2>/dev/null \
        | awk '$1 ~ /^ii/ {print $2}' | sort -u)
    for pkg in "${installed[@]}"; do is_installed["${pkg}"]=1; done
    # AsirOS images carry ADE as files copied in by build-rootfs.sh, not as asiros-* packages.
    if [[ "${OS_ID}" == "asiros" && -z "${is_installed[asiros-session]:-}" ]]; then
        update_asiros_files
    fi
    (( ${#installed[@]} > 0 )) \
        || die "ADE is not installed on this system. Run 'bash install.sh' without --update to install it."
    if [[ -n "${APT_REPO_URI}" ]]; then
        die "ADE from an APT repository updates with: sudo apt update && sudo apt upgrade"
    fi

    resolve_package_source
    cat <<EOF
${C_BOLD}Update Plan${C_RESET}
  1. ADE packages       : ${#installed[@]} installed (${installed[*]})
  2. Package source     : ${PKG_SOURCE_DESC}
  3. Left unchanged     : users, /home, display manager, boot target, /etc/os-release,
                          other desktops
  4. Takes effect       : at your next login (log out and back in)

EOF
    if [[ "${MODE}" == "dry-run" ]]; then
        [[ -z "${LOCAL_DEBS_DIR}" ]] || verify_local_debs_dir "${LOCAL_DEBS_DIR}"
        ok "Dry-run completed cleanly. No system changes were made."
        exit 0
    fi

    setup_sudo
    confirm_action "Update the ADE packages on ${OS_PRETTY_NAME:-this system}?" \
        || die "Update cancelled by user. No changes were made."
    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/asiros-ade-update.XXXXXX")"
    trap 'rm -rf "${WORK_DIR}"' EXIT
    if [[ "${PKG_SOURCE}" == "release" ]]; then
        download_github_release_bundle "${WORK_DIR}"
    elif [[ "${PKG_SOURCE}" == "source" ]]; then
        build_from_source "${WORK_DIR}"
    fi
    verify_local_debs_dir "${LOCAL_DEBS_DIR}"

    shopt -s nullglob
    for deb in "${LOCAL_DEBS_DIR}"/*.deb; do
        pkg="$(dpkg-deb -f "${deb}" Package 2>/dev/null || true)"
        if [[ -n "${pkg}" && -n "${is_installed[${pkg}]:-}" ]]; then
            update_debs+=("${deb}")
        fi
    done
    shopt -u nullglob
    (( ${#update_debs[@]} > 0 )) || die "The new packages do not include any of the installed ADE packages."

    info "Updating ${#update_debs[@]} ADE packages..."
    ${SUDO} apt-get update
    ${SUDO} env DEBIAN_FRONTEND=noninteractive apt-get install -y --reinstall --no-install-recommends "${update_debs[@]}"
    ok "ADE updated. Log out and back in to start the new version."
    exit 0
}

# AsirOS: refresh the ADE files the image was built with (scripts/refresh-ade-files.sh), and
# recompile the shell exactly as build-rootfs.sh does. Live-ISO-only files are not touched.
SHELL_BUILD_TOOLS=(cmake make g++ qt6-base-dev qt6-declarative-dev qt6-declarative-dev-tools libkf6windowsystem-dev libkdecorations3-dev libkf6coreaddons-dev)
update_asiros_files() {
    local where="${REPO_URL}, ref '${SOURCE_REF}'"
    [[ -z "$(local_source_tree)" ]] || where="$(local_source_tree)"
    cat <<EOF
${C_BOLD}Update Plan${C_RESET}
  1. What changes       : the ADE desktop files of ${OS_PRETTY_NAME:-AsirOS} (session, shell,
                          design system, KWin and login-screen defaults) and the compiled shell
  2. Source             : ${where}
  3. Build tools        : ${SHELL_BUILD_TOOLS[*]}
                          (installed if missing, marked removable with 'sudo apt autoremove')
  4. Left unchanged     : users, /home, your settings, installed apps, boot setup.
                          Changed /etc files are kept as <file>.asiros-old.
  5. Takes effect       : at your next login (log out and back in)

EOF
    if [[ "${MODE}" == "dry-run" ]]; then
        ok "Dry-run completed cleanly. No system changes were made."
        exit 0
    fi

    setup_sudo
    confirm_action "Update ADE on ${OS_PRETTY_NAME:-this system}?" \
        || die "Update cancelled by user. No changes were made."
    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/asiros-ade-update.XXXXXX")"
    trap 'rm -rf "${WORK_DIR}"' EXIT
    install_build_tools "${SHELL_BUILD_TOOLS[@]}"
    fetch_source_tree "${WORK_DIR}"
    [[ -x "${SRC_TREE}/scripts/refresh-ade-files.sh" ]] \
        || die "This source version (${SOURCE_REF}) has no scripts/refresh-ade-files.sh. Nothing was changed."

    info "Compiling the ADE shell (this takes a minute)..."
    local build="${WORK_DIR}/native-build"
    if ! { cmake -S "${SRC_TREE}/desktop/shell/native" -B "${build}" \
               -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
           && cmake --build "${build}" -j"$(nproc)"; } > "${WORK_DIR}/build.log" 2>&1; then
        tail -n 25 "${WORK_DIR}/build.log" >&2
        die "Compiling the ADE shell failed (full log above). Nothing was changed."
    fi
    ok "Compiled the ADE shell."

    ${SUDO} bash "${SRC_TREE}/scripts/refresh-ade-files.sh" --native-build "${build}" "${SRC_TREE}" \
        || die "Refreshing the ADE files failed."
    ok "ADE updated. Log out and back in to start the new version."
    exit 0
}

# When install.sh runs from a checkout of the repository, build that tree.
local_source_tree() {
    local here
    here="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)" || return 0
    if [[ -x "${here}/scripts/build-packages.sh" && -d "${here}/packages/asiros-ade" ]]; then
        printf '%s\n' "${here}"
    fi
}

# Build tools needed by scripts/build-packages.sh (dpkg-checkbuilddeps wants build-essential).
BUILD_TOOLS=(build-essential debhelper dpkg-dev fakeroot python3 ca-certificates curl)
# The compiled shell (asiros-shell-native) needs Qt >= 6.8 and KF6 headers.
NATIVE_BUILD_TOOLS=(cmake qt6-base-dev qt6-declarative-dev qt6-declarative-dev-tools libkf6windowsystem-dev libkdecorations3-dev libkf6coreaddons-dev)
# Install the packages named in "$@" that are missing, marked automatic so 'apt autoremove'
# can remove them later; nothing is removed now.
install_build_tools() {
    local missing=() pkg
    for pkg in "$@"; do
        dpkg-query -W -f='${Status}' "${pkg}" 2>/dev/null | grep -q "install ok installed" || missing+=("${pkg}")
    done
    if (( ${#missing[@]} > 0 )); then
        info "Installing build tools: ${missing[*]}"
        ${SUDO} apt-get update
        ${SUDO} env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${missing[@]}"
        ${SUDO} apt-mark auto "${missing[@]}" >/dev/null
    fi
}

# Sets SRC_TREE: this checkout when install.sh runs from one, else the downloaded SOURCE_REF.
SRC_TREE=""
fetch_source_tree() {
    local work_dir="$1"
    SRC_TREE="$(local_source_tree)"
    [[ -z "${SRC_TREE}" ]] || return 0
    local tarball_url="${REPO_URL}/archive/${SOURCE_REF}.tar.gz"
    info "Downloading source code (${SOURCE_REF}) from ${REPO_URL}..."
    curl --proto '=https' --tlsv1.2 -fsSL "${tarball_url}" -o "${work_dir}/source.tar.gz" \
        || die "Could not download ${tarball_url}. Nothing was changed."
    mkdir -p "${work_dir}/source"
    tar -xzf "${work_dir}/source.tar.gz" -C "${work_dir}/source" --strip-components=1 \
        || die "The downloaded source archive is damaged. Nothing was changed."
    SRC_TREE="${work_dir}/source"
}

build_from_source() {
    local work_dir="$1"
    local src

    local tools=("${BUILD_TOOLS[@]}")
    local qt_candidate
    qt_candidate="$(apt-cache policy qt6-base-dev 2>/dev/null | awk '/Candidate:/ {print $2; exit}')"
    if [[ -n "${qt_candidate}" && "${qt_candidate}" != "(none)" ]] && dpkg --compare-versions "${qt_candidate}" ge 6.8; then
        tools+=("${NATIVE_BUILD_TOOLS[@]}")
    else
        warn "Qt 6.8 is not available here; the compiled ADE shell is skipped and ADE uses its single-window shell."
    fi

    install_build_tools "${tools[@]}"
    fetch_source_tree "${work_dir}"
    src="${SRC_TREE}"
    [[ -x "${src}/scripts/build-packages.sh" ]] || die "scripts/build-packages.sh not found in ${src}."

    info "Building ADE packages for ${TARGET_SUITE} (this takes a minute)..."
    local build_root="${work_dir}/build"
    if ! ASIROS_BUILD_ROOT="${build_root}" ASIROS_UBUNTU_SUITE="${TARGET_SUITE}" \
            bash "${src}/scripts/build-packages.sh" --ade-only > "${work_dir}/build.log" 2>&1; then
        tail -n 25 "${work_dir}/build.log" >&2
        die "Building the ADE packages failed (full log above). No ADE packages were installed."
    fi
    ok "Built ADE packages from source."
    LOCAL_DEBS_DIR="${build_root}/debs"
}

download_github_release_bundle() {
    local work_dir="$1"
    local bundle_name rel_url
    bundle_name="$(release_bundle_name)"
    rel_url="$(release_bundle_url)"

    local sums_url="${rel_url%/*}/SHA256SUMS"
    local sig_url="${rel_url%/*}/SHA256SUMS.asc"
    curl --proto '=https' --tlsv1.2 -fL --progress-bar "${rel_url}" -o "${work_dir}/${bundle_name}"
    curl --proto '=https' --tlsv1.2 -fsSL "${sums_url}" -o "${work_dir}/SHA256SUMS"
    curl --proto '=https' --tlsv1.2 -fsSL "${sig_url}" -o "${work_dir}/SHA256SUMS.asc"

    local keyring="${KEYRING_PATH:-${KEYRING_DEST}}"
    [[ -f "${keyring}" ]] || die "Release signature verification requires a verified GPG keyring (--keyring or ${KEYRING_DEST}). Refusing to trust unverified checksums from the same origin."
    verify_keyring_fingerprint "${keyring}"
    gpgv --keyring "${keyring}" "${work_dir}/SHA256SUMS.asc" "${work_dir}/SHA256SUMS" \
        || die "Release GPG signature verification FAILED."
    (cd "${work_dir}" && grep -F "  ${bundle_name}" SHA256SUMS | sha256sum --strict -c - >/dev/null) \
        || die "Release bundle SHA-256 verification FAILED."
    ok "Verified release bundle signature and SHA-256 checksum."

    mkdir -p "${work_dir}/debs"
    tar -xzf "${work_dir}/${bundle_name}" -C "${work_dir}/debs"
    LOCAL_DEBS_DIR="${work_dir}/debs"
}

write_manifest() {
    local dm_installed="$1"
    local dm_name="$2"
    local prev_target="$3"
    local target_changed="$4"
    local repo_configured="$5"
    shift 5
    local installed_pkgs=("$@")

    local tmp_json
    tmp_json="$(mktemp)"
    python3 - "${tmp_json}" "${ADE_VERSION}" "${PROFILE}" "${CHANNEL}" "${TARGET_SUITE}" \
        "${dm_installed}" "${dm_name}" "${prev_target}" "${target_changed}" "${repo_configured}" \
        "${installed_pkgs[@]}" <<'PYEOF'
import datetime, json, sys
out, ver, profile, channel, suite, dm_inst, dm_name, prev_tgt, tgt_chg, repo_cfg = sys.argv[1:11]
pkgs = sys.argv[11:]
data = {
    "schema_version": 1,
    "ade_version": ver,
    "installed_utc": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "profile": profile,
    "channel": channel,
    "target_suite": suite,
    "ade_packages": sorted(set(pkgs)),
    "repo_files": [
        "/etc/apt/sources.list.d/asiros-ade.sources",
        "/usr/share/keyrings/asiros-ade-archive-keyring.gpg",
    ] if repo_cfg == "true" else [],
    "session_files": [
        "/usr/share/wayland-sessions/asiros-ade.desktop",
    ],
    "display_manager": {
        "installed_by_ade": dm_inst == "true",
        "name": dm_name,
    },
    "boot_target": {
        "changed_by_ade": tgt_chg == "true",
        "previous_default": prev_tgt,
        "set_to": "graphical.target" if tgt_chg == "true" else prev_tgt,
    },
}
with open(out, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
PYEOF
    ${SUDO} install -Dm0644 "${tmp_json}" "${MANIFEST_FILE}"
    rm -f "${tmp_json}"
    ok "Recorded installation manifest: ${MANIFEST_FILE}"
}

# --- Main flow ----------------------------------------------------------------
banner
parse_os_release "${OS_RELEASE_PATH}"
HOST_ARCH="$(detect_arch)"
evaluate_compatibility "${HOST_ARCH}"

RAM_MIB="$(detect_ram_mib)"
DISK_MIB="$(detect_disk_free_mib)"
GFX_MODE="$(detect_graphics_mode)"
EXISTING_DM="$(detect_display_manager)"
EXISTING_SESSIONS="$(detect_existing_sessions)"
NET_BACKEND="$(detect_network_backend)"
SSH_STATUS="$(detect_ssh_active)"
USER_COUNT="$(count_human_users)"
APT_HEALTH="$(check_apt_dpkg_health)"

cat <<EOF

${C_BOLD}System Detection Summary${C_RESET}
  Operating System : ${OS_PRETTY_NAME:-${OS_ID:-unknown}}
  OS ID / Suite    : ${OS_ID:-unknown} / ${OS_CODENAME:-unknown} (mapped: ${TARGET_FAMILY:-none}/${TARGET_SUITE:-none})
  Architecture     : ${HOST_ARCH}
  Profile / Channel: ${PROFILE} (${META_PACKAGE}) / ${CHANNEL}
  Memory / Disk    : ${RAM_MIB} MiB RAM / ${DISK_MIB} MiB free on /
  Graphics Path    : ${GFX_MODE}
  Display Manager  : ${EXISTING_DM}
  Existing Sessions: ${EXISTING_SESSIONS}
  Network Backend  : ${NET_BACKEND} (preserved)
  SSH Service      : ${SSH_STATUS}
  Existing Users   : ${USER_COUNT} standard account(s) (preserved, never modified)
  APT / DPKG Health: ${APT_HEALTH}

EOF

if [[ "${COMPAT_STATUS}" != "supported" ]]; then
    err "Compatibility Check FAILED: ${COMPAT_REASON}"
    err "No changes were made to your system."
    exit 1
fi
ok "Compatibility Check PASSED: ${COMPAT_REASON}"

if [[ "${RAM_MIB}" -gt 0 && "${RAM_MIB}" -lt 2048 ]]; then
    warn "System has ${RAM_MIB} MiB RAM (2048 MiB+ recommended for comfortable desktop use)."
fi
if [[ "${DISK_MIB}" -gt 0 && "${DISK_MIB}" -lt 3072 ]]; then
    warn "Low free disk space on /: ${DISK_MIB} MiB (at least 4096 MiB recommended)."
fi
if [[ "${APT_HEALTH}" == "needs-repair" ]]; then
    err "DPKG reports interrupted or unconfigured packages ('dpkg --audit' is non-empty)."
    err "Run 'sudo dpkg --configure -a && sudo apt-get install -f' before installing ADE."
    [[ "${MODE}" == "check" ]] && exit 1
    exit 1
fi

if [[ "${MODE}" == "check" ]]; then
    ok "Pre-flight --check completed cleanly. No system changes were made."
    exit 0
fi

if [[ "${UPDATE_MODE}" == "true" ]]; then
    run_update
fi

# AsirOS ships ADE as its own desktop: there is nothing to install on it.
if [[ "${OS_ID}" == "asiros" ]]; then
    ok "ADE is already part of ${OS_PRETTY_NAME:-AsirOS}; this installer is for other Debian and Ubuntu systems."
    info "To update ADE to the latest version: bash install.sh --update"
    info "No changes were made."
    exit 0
fi

resolve_package_source

# --- Installation Plan --------------------------------------------------------
DM_PLAN="Preserve existing display manager (${EXISTING_DM})"
if [[ "${EXISTING_DM}" == "none" ]]; then
    if [[ "${KEEP_DM}" == "true" ]]; then
        DM_PLAN="No display manager installed (--keep-display-manager set; skipping DM install)"
    else
        DM_PLAN="Offer to install SDDM display manager (CLI-to-GUI mode; requires confirmation)"
    fi
fi

cat <<EOF
${C_BOLD}Installation Plan${C_RESET}
  1. Target metapackage : ${META_PACKAGE} (profile=${PROFILE}, channel=${CHANNEL})
  2. Package source     : ${PKG_SOURCE_DESC}
  3. Session entry      : /usr/share/wayland-sessions/asiros-ade.desktop
  4. Display manager    : ${DM_PLAN}
  5. User preservation  : Existing users, passwords, UIDs/GIDs, /home/*, SSH, network,
                          firewall, /etc/os-release, and other desktops remain untouched.
  6. Reboot policy      : Never automatically reboots (--no-reboot=${NO_REBOOT}).
  7. Install manifest   : ${MANIFEST_FILE}

EOF

if [[ "${MODE}" == "dry-run" ]]; then
    if [[ -n "${LOCAL_DEBS_DIR}" ]]; then
        verify_local_debs_dir "${LOCAL_DEBS_DIR}"
    fi
    ok "Dry-run completed cleanly. No system changes were made."
    exit 0
fi

# --- Real installation --------------------------------------------------------
if [[ "${RAM_MIB}" -gt 0 && "${RAM_MIB}" -lt 1024 ]]; then
    die "Insufficient RAM (${RAM_MIB} MiB). Minimum 1024 MiB required."
fi
if [[ "${DISK_MIB}" -gt 0 && "${DISK_MIB}" -lt 2048 ]]; then
    die "Insufficient free disk space on / (${DISK_MIB} MiB). Minimum 2048 MiB required."
fi

setup_sudo
confirm_action "Proceed with installing AsirOS ADE (${META_PACKAGE}) on ${OS_PRETTY_NAME:-this system}?" \
    || die "Installation cancelled by user. No changes were made."

# Snapshot /etc/os-release checksum before install to prove host OS identity is untouched.
OS_REL_SHA_BEFORE="$(sha256sum /etc/os-release | awk '{print $1}')"

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/asiros-ade-install.XXXXXX")"
trap 'rm -rf "${WORK_DIR}"' EXIT

REPO_CONFIGURED="false"
INSTALLED_ADE_PKGS=()

if [[ -n "${APT_REPO_URI}" ]]; then
    progress_bar 1 4 "Configuring signed ADE APT repository"
    configure_signed_apt_repo "${APT_REPO_URI}" "${KEYRING_PATH}"
    REPO_CONFIGURED="true"
    progress_bar 2 4 "Updating APT package index"
    run_step "Refreshing APT metadata" ${SUDO} apt-get update
    progress_bar 3 4 "Installing ${META_PACKAGE}"
    run_step "Installing ${META_PACKAGE} via native APT" ${SUDO} env DEBIAN_FRONTEND=noninteractive apt-get install -y "${META_PACKAGE}"
else
    progress_bar 1 4 "Acquiring & verifying ADE packages"
    if [[ "${PKG_SOURCE}" == "release" ]]; then
        download_github_release_bundle "${WORK_DIR}"
    elif [[ "${PKG_SOURCE}" == "source" ]]; then
        build_from_source "${WORK_DIR}"
    fi
    verify_local_debs_dir "${LOCAL_DEBS_DIR}"
    progress_bar 2 4 "Selecting standalone ADE packages"
    info "Installing verified ADE packages from ${LOCAL_DEBS_DIR}..."
    shopt -s nullglob
    ADE_DEBS=()
    for deb in "${LOCAL_DEBS_DIR}"/asiros-*.deb; do
        base="$(basename "${deb}")"
        # Never install OS-replacing asir-base/asir-branding/asiros-desktop during standalone ADE install.
        case "${base}" in
            asiros-desktop_*) continue ;;
            asiros-ade-full_*) [[ "${PROFILE}" == "full" ]] || continue ;;
            asiros-ade_*)      [[ "${PROFILE}" == "standard" || "${PROFILE}" == "full" ]] || continue ;;
        esac
        ADE_DEBS+=("${deb}")
    done
    shopt -u nullglob
    (( ${#ADE_DEBS[@]} > 0 )) || die "No standalone asiros-*.deb packages found in ${LOCAL_DEBS_DIR}."

    progress_bar 3 4 "Installing ${#ADE_DEBS[@]} verified ADE package(s)"
    run_step "Refreshing APT metadata" ${SUDO} apt-get update
    run_step "Installing ${#ADE_DEBS[@]} ADE packages via native APT" ${SUDO} env DEBIAN_FRONTEND=noninteractive apt-get install -y --reinstall --no-install-recommends "${ADE_DEBS[@]}"
fi
progress_bar 4 4 "Finalizing desktop session & integrity checks"

mapfile -t INSTALLED_ADE_PKGS < <(dpkg-query -W -f='${Package}\n' 'asiros-*' 2>/dev/null | sort -u)

# Refresh desktop database so existing and ADE entries are indexed.
if command -v update-desktop-database >/dev/null 2>&1; then
    ${SUDO} update-desktop-database -q /usr/share/applications || true
fi

# --- CLI-to-GUI Display Manager & Boot Target (explicit authorization only) ---
DM_INSTALLED_BY_ADE="false"
DM_NAME="${EXISTING_DM}"
PREV_TARGET="$(systemctl get-default 2>/dev/null || printf 'unknown')"
TARGET_CHANGED="false"

if [[ "${EXISTING_DM}" == "none" && "${KEEP_DM}" == "false" ]]; then
    if confirm_action "No graphical login manager was detected. Install SDDM for graphical login?"; then
        # Without a theme SDDM shows its bare fallback login screen.
        # On Debian the theme's background comes from desktop-base.
        sddm_theme=(sddm-theme-breeze)
        [[ "${TARGET_FAMILY}" == "debian" ]] && sddm_theme=(sddm-theme-debian-breeze desktop-base)
        ${SUDO} env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends sddm "${sddm_theme[@]}"
        DM_INSTALLED_BY_ADE="true"
        DM_NAME="sddm"
        ok "Installed SDDM graphical login manager (autologin is NOT enabled)."
    else
        info "Skipped display manager installation. You can start ADE from a Wayland login manager later."
    fi
fi

if [[ "${PREV_TARGET}" != "graphical.target" && "${DM_NAME}" != "none" ]]; then
    if confirm_action "Current boot target is '${PREV_TARGET}'. Switch default boot target to 'graphical.target'?"; then
        ${SUDO} systemctl set-default graphical.target
        TARGET_CHANGED="true"
        ok "Default boot target set to graphical.target (previous target '${PREV_TARGET}' recorded in manifest)."
    else
        info "Preserved existing default boot target '${PREV_TARGET}'."
    fi
fi

write_manifest "${DM_INSTALLED_BY_ADE}" "${DM_NAME}" "${PREV_TARGET}" "${TARGET_CHANGED}" "${REPO_CONFIGURED}" \
    "${INSTALLED_ADE_PKGS[@]}"

# --- Post-install verification ------------------------------------------------
OS_REL_SHA_AFTER="$(sha256sum /etc/os-release | awk '{print $1}')"
[[ "${OS_REL_SHA_BEFORE}" == "${OS_REL_SHA_AFTER}" ]] \
    || die "Verification warning: /etc/os-release changed unexpectedly during installation!"
[[ -f /usr/share/wayland-sessions/asiros-ade.desktop ]] \
    || die "Verification failed: /usr/share/wayland-sessions/asiros-ade.desktop not found."
[[ -x /usr/libexec/asiros-session && -x /usr/libexec/asiros-shell ]] \
    || die "Verification failed: ADE session binaries missing in /usr/libexec."

TOTAL_ELAPSED=$(( $(date +%s) - UI_START_TS ))
ok "Verification PASSED: ADE Wayland session registered and host /etc/os-release preserved intact (${TOTAL_ELAPSED}s)."

cat <<EOF

${C_BOLD}AsirOS ADE ${ADE_VERSION} Installation Complete${C_RESET}
  - Session entry : /usr/share/wayland-sessions/asiros-ade.desktop
  - Manifest      : ${MANIFEST_FILE}
  - Your existing user accounts, passwords, home files, SSH, and OS settings were preserved.

${C_BOLD}Next Steps (no automatic reboot was performed):${C_RESET}
  1. Log out (or reboot when convenient, e.g. 'sudo systemctl reboot').
  2. On your graphical login screen, choose "Asir Desktop Environment (Wayland)".
  3. Sign in with your existing Linux username and password.
  4. To update later:    bash update.sh
  5. To uninstall safely: bash uninstall.sh
EOF
