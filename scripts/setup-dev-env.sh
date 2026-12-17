#!/usr/bin/env bash
set -euo pipefail

# AsirOS 1.0 — Isolated Ubuntu LTS Development & Build Host Setup
# Installs required OS build, packaging, ISO generation, SBOM, and QEMU/KVM tools.
# Run ONLY inside an isolated Ubuntu Server LTS build VM / WSL2 Linux environment.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/base/config/asir-release.env"

log()  { printf '[setup-dev-env] %s\n' "$*"; }
die()  { printf '[setup-dev-env] ERROR: %s\n' "$*" >&2; exit 1; }

if [[ "$(uname -s)" != "Linux" ]]; then
    die "This script must run inside an isolated Ubuntu Linux build environment."
fi

if [[ "${EUID}" -ne 0 ]]; then
    die "Please run with sudo: sudo ./scripts/setup-dev-env.sh"
fi

if [[ ! -r /etc/os-release ]]; then
    die "/etc/os-release not found; unsupported Linux host."
fi

# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != "ubuntu" && "${ID_LIKE:-}" != *"ubuntu"* && "${ID:-}" != "debian" ]]; then
    die "Ubuntu LTS build host recommended (detected: ${PRETTY_NAME:-unknown})."
fi

BUILD_ROOT_CANON="$(realpath -m "${ASIROS_BUILD_ROOT}")"
case "${BUILD_ROOT_CANON}" in
    ""|"/"|"/bin"|"/boot"|"/dev"|"/etc"|"/home"|"/lib"|"/lib64"|"/proc"|"/root"|"/run"|"/sbin"|"/sys"|"/usr"|"/var")
        die "Refusing unsafe ASIROS_BUILD_ROOT='${BUILD_ROOT_CANON}'."
        ;;
esac

# Walk up to nearest existing ancestor directory before inspecting filesystem type
PROBE_DIR="${BUILD_ROOT_CANON}"
while [[ ! -d "${PROBE_DIR}" && "${PROBE_DIR}" != "/" ]]; do
    PROBE_DIR="$(dirname "${PROBE_DIR}")"
done
FSTYPE="$(df -PT "${PROBE_DIR}" | awk 'NR==2 {print $2}')"
case "${FSTYPE}" in
    ntfs|fuseblk|drvfs|9p|cifs|vfat)
        die "ASIROS_BUILD_ROOT (${BUILD_ROOT_CANON}) is on non-POSIX filesystem '${FSTYPE}'. Use a native ext4/btrfs/xfs path."
        ;;
esac

log "Detected build host: ${PRETTY_NAME:-Linux}"
log "Updating APT package lists..."
export DEBIAN_FRONTEND=noninteractive
apt-get update

REQUIRED_PACKAGES=(
    # Rootfs construction
    mmdebstrap
    debootstrap
    ubuntu-keyring
    # Packaging & repository management
    dpkg-dev
    debhelper
    dh-make
    devscripts
    fakeroot
    lintian
    reprepro
    gnupg
    # ISO & bootloader generation
    squashfs-tools
    xorriso
    librsvg2-bin
    grub-common
    grub2-common
    grub-pc-bin
    grub-efi-amd64-bin
    mtools
    dosfstools
    zstd
    # Virtualization & testing
    qemu-system-x86
    qemu-utils
    ovmf
    psmisc
    # Validation & scripting
    shellcheck
    nftables
    python3
    python3-venv
    jq
    curl
    git
    rsync
    ca-certificates
)

log "Installing ${#REQUIRED_PACKAGES[@]} build & verification packages..."
apt-get install -y --no-install-recommends "${REQUIRED_PACKAGES[@]}"

mkdir -p "${BUILD_ROOT_CANON}"/{debs,rootfs,iso-staging,out,work}
if [[ -n "${SUDO_USER:-}" ]]; then
    chown -R "${SUDO_USER}:${SUDO_USER}" "${BUILD_ROOT_CANON}"/{debs,out,work}
    if getent group kvm >/dev/null 2>&1; then
        usermod -aG kvm "${SUDO_USER}" || true
        log "Added '${SUDO_USER}' to 'kvm' group (re-login to activate KVM acceleration)."
    fi
fi

log "Tool verification:"
for tool in mmdebstrap mksquashfs xorriso rsvg-convert grub-mkstandalone dpkg-buildpackage qemu-system-x86_64 shellcheck python3 nft; do
    if command -v "${tool}" >/dev/null 2>&1; then
        printf '  [OK] %s -> %s\n' "${tool}" "$(command -v "${tool}")"
    else
        die "Required tool missing after install: ${tool}"
    fi
done

log "Build host ready. Isolated build root: ${BUILD_ROOT_CANON}"
