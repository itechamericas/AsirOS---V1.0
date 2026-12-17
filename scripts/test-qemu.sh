#!/usr/bin/env bash
set -euo pipefail

# AsirOS 1.0 — QEMU/KVM Virtual Machine Runner
# Boots AsirOS-1.0-amd64.iso in UEFI (OVMF with writable NVRAM vars) or Legacy BIOS mode.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/base/config/asir-release.env"

MODE="uefi"
ISO_PATH="${ASIROS_BUILD_ROOT}/out/${ASIROS_ISO_FILENAME}"
RAM_MB="2048"
CPUS="2"
HEADLESS="false"
TMP_OVMF_VARS=""

cleanup() {
    if [[ -n "${TMP_OVMF_VARS}" && -f "${TMP_OVMF_VARS}" ]]; then
        rm -f "${TMP_OVMF_VARS}"
    fi
}
trap cleanup EXIT INT TERM

usage() {
    cat <<EOF
Usage: $0 [--mode uefi|bios] [--iso PATH] [--ram MB] [--cpus N] [--headless]
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --mode)     MODE="${2:?}"; shift 2 ;;
        --iso)      ISO_PATH="${2:?}"; shift 2 ;;
        --ram)      RAM_MB="${2:?}"; shift 2 ;;
        --cpus)     CPUS="${2:?}"; shift 2 ;;
        --headless) HEADLESS="true"; shift ;;
        -h|--help)  usage; exit 0 ;;
        *)          printf 'Unknown option: %s\n' "$1" >&2; usage; exit 1 ;;
    esac
done

[[ -f "${ISO_PATH}" ]] || { printf 'ISO not found: %s\n' "${ISO_PATH}" >&2; exit 1; }
command -v qemu-system-x86_64 >/dev/null 2>&1 || { printf 'qemu-system-x86_64 not installed.\n' >&2; exit 1; }

QEMU_ARGS=(
    -m "${RAM_MB}"
    -smp "${CPUS}"
    -cdrom "${ISO_PATH}"
    -boot d
    -netdev "user,id=net0"
    -device "virtio-net-pci,netdev=net0"
    -rtc base=utc
)

if [[ -r /dev/kvm && -w /dev/kvm ]]; then
    QEMU_ARGS+=(-enable-kvm -cpu host)
else
    printf '[test-qemu] /dev/kvm unavailable; falling back to TCG software emulation.\n'
    QEMU_ARGS+=(-cpu qemu64)
fi

if [[ "${MODE}" == "uefi" ]]; then
    OVMF_CODE=""
    OVMF_VARS=""
    if [[ -f /usr/share/OVMF/OVMF_CODE_4M.fd && -f /usr/share/OVMF/OVMF_VARS_4M.fd ]]; then
        OVMF_CODE="/usr/share/OVMF/OVMF_CODE_4M.fd"
        OVMF_VARS="/usr/share/OVMF/OVMF_VARS_4M.fd"
    elif [[ -f /usr/share/OVMF/OVMF_CODE.fd && -f /usr/share/OVMF/OVMF_VARS.fd ]]; then
        OVMF_CODE="/usr/share/OVMF/OVMF_CODE.fd"
        OVMF_VARS="/usr/share/OVMF/OVMF_VARS.fd"
    elif [[ -f /usr/share/ovmf/OVMF.fd ]]; then
        OVMF_CODE="/usr/share/ovmf/OVMF.fd"
    fi
    [[ -n "${OVMF_CODE}" ]] || { printf 'OVMF UEFI firmware not found. Install package ovmf.\n' >&2; exit 1; }
    QEMU_ARGS+=(-drive "if=pflash,format=raw,readonly=on,file=${OVMF_CODE}")
    if [[ -n "${OVMF_VARS}" ]]; then
        TMP_OVMF_VARS="$(mktemp "${TMPDIR:-/tmp}/asiros-ovmf-vars.XXXXXX.fd")"
        cp "${OVMF_VARS}" "${TMP_OVMF_VARS}"
        QEMU_ARGS+=(-drive "if=pflash,format=raw,file=${TMP_OVMF_VARS}")
    fi
elif [[ "${MODE}" != "bios" ]]; then
    printf 'Invalid mode: %s (expected uefi or bios)\n' "${MODE}" >&2
    exit 1
fi

if [[ "${HEADLESS}" == "true" ]]; then
    QEMU_ARGS+=(-nographic -serial mon:stdio)
else
    QEMU_ARGS+=(-vga virtio -display default)
fi

printf '[test-qemu] Launching QEMU (%s) with %s...\n' "${MODE}" "${ISO_PATH}"
qemu-system-x86_64 "${QEMU_ARGS[@]}"
