#!/usr/bin/env bash
# AsirOS 1.0 — In-guest checks for a system installed by the graphical installer (Phase 3.5).
# Runs INSIDE the installed (disk-booted) system as root. Same output format as
# guest-runtime-checks.sh:
#   CHECK PASS <name> | CHECK FAIL <name> <detail> | CHECK SKIP <name> <reason>
# and finishes with: ASIROS_INSTALL_RESULT pass=N fail=N skip=N
#
# usage: sudo bash guest-install-checks.sh USER HOSTNAME uefi|bios [LIVE_ONLY_PKG...]
# Driven by tests/smoke/qemu-install-test.py, which passes the account and hostname it entered
# in the installer and the package names from base/packages/installer-live.list.
set -uo pipefail

PASS=0
FAIL=0
SKIP=0
pass() { PASS=$((PASS + 1)); printf 'CHECK PASS %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'CHECK FAIL %s %s\n' "$1" "${2:-}"; }
skip() { SKIP=$((SKIP + 1)); printf 'CHECK SKIP %s %s\n' "$1" "${2:-}"; }
installed() { [[ "$(dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null)" == "installed" ]]; }

if [[ "${EUID}" -ne 0 ]]; then
    echo "guest-install-checks.sh must run as root (use sudo)." >&2
    exit 2
fi
if (( $# < 3 )); then
    echo "usage: $0 USER HOSTNAME uefi|bios [LIVE_ONLY_PKG...]" >&2
    exit 2
fi
USER_NAME=$1
HOST_NAME=$2
FIRMWARE=$3
shift 3
LIVE_USER="asir"

# --- Identity chosen in the installer ---
if [[ "$(hostname)" == "${HOST_NAME}" ]]; then pass hostname; else fail hostname "got $(hostname)"; fi

if uid="$(id -u "${USER_NAME}" 2>/dev/null)"; then
    if [[ "${uid}" == "1000" ]]; then pass user-uid-1000; else fail user-uid-1000 "uid=${uid}"; fi
    if id -nG "${USER_NAME}" | tr ' ' '\n' | grep -qx sudo; then pass user-in-sudo; else fail user-in-sudo; fi
else
    fail user-exists "${USER_NAME} missing"
fi

# The account's sudo must ask for its password (-k ignores any cached credential).
if runuser -u "${USER_NAME}" -- sudo -n -k true >/dev/null 2>&1; then
    fail sudo-requires-password "sudo -n succeeded without a password"
else
    pass sudo-requires-password
fi

# --- No live-session access left behind ---
if getent passwd "${LIVE_USER}" >/dev/null; then fail live-user-removed; else pass live-user-removed; fi
if [[ "$(passwd -S root | awk '{print $2}')" == "L" ]]; then pass root-locked; else fail root-locked "$(passwd -S root)"; fi
if grep -rqs 'NOPASSWD' /etc/sudoers /etc/sudoers.d; then
    fail no-nopasswd-sudo "$(grep -rls 'NOPASSWD' /etc/sudoers /etc/sudoers.d | head -n 1)"
else
    pass no-nopasswd-sudo
fi
autologin=""
for f in /etc/systemd/system/getty@tty1.service.d/autologin.conf \
         /etc/systemd/system/serial-getty@ttyS0.service.d/autologin.conf; do
    [[ -e "${f}" ]] && autologin="${f}"
done
# Desktop image: SDDM must not autologin anyone ([Autologin] User=).
sddm_autologin="$(grep -Els '^[[:space:]]*User[[:space:]]*=[[:space:]]*[^[:space:]]' /etc/sddm.conf /etc/sddm.conf.d/*.conf 2>/dev/null | head -n 1 || true)"
[[ -n "${sddm_autologin}" ]] && autologin="${sddm_autologin}"
if [[ -z "${autologin}" ]]; then pass no-autologin; else fail no-autologin "${autologin}"; fi

leftover=""
for p in /etc/calamares /usr/share/asiros-installer /usr/libexec/asiros-installer \
         /etc/systemd/system/asiros-installer.service \
         /etc/systemd/system/sddm.service.d/10-asiros-installer-mode.conf \
         /etc/polkit-1/rules.d/49-asiros-live-packagekit.rules \
         /etc/xdg/kscreenlockerrc \
         /usr/share/applications/asiros-install.desktop; do
    [[ -e "${p}" ]] && leftover="${p}"
done
if [[ -z "${leftover}" ]]; then pass installer-files-removed; else fail installer-files-removed "${leftover}"; fi

still=""
for pkg in "$@" live-boot live-boot-initramfs-tools; do
    installed "${pkg}" && still="${still} ${pkg}"
done
if [[ -z "${still}" ]]; then pass live-only-packages-purged; else fail live-only-packages-purged "${still# }"; fi

# --- Disk layout and boot ---
if findmnt -n /boot >/dev/null; then pass boot-separate-partition; else fail boot-separate-partition; fi
if [[ "${FIRMWARE}" == "uefi" ]]; then
    if installed grub-efi-amd64 && ! installed grub-pc; then pass bootloader-package; else fail bootloader-package "expected grub-efi-amd64 only"; fi
    efi_opts="$(findmnt -n -o OPTIONS /boot/efi 2>/dev/null || true)"
    if [[ "${efi_opts}" == *fmask=0077* && "${efi_opts}" == *dmask=0077* ]]; then
        pass esp-not-world-readable
    else
        fail esp-not-world-readable "${efi_opts:-not mounted}"
    fi
else
    if installed grub-pc && ! installed grub-efi-amd64; then pass bootloader-package; else fail bootloader-package "expected grub-pc only"; fi
    skip esp-not-world-readable "BIOS install has no ESP"
fi

# --- First boot of an installed system ---
if [[ "$(cat /etc/machine-id 2>/dev/null)" =~ ^[0-9a-f]{32}$ ]]; then pass machine-id; else fail machine-id; fi
fb_result="$(systemctl show -p Result --value asiros-firstboot.service 2>/dev/null)"
fb_state="$(systemctl show -p ActiveState --value asiros-firstboot.service 2>/dev/null)"
if [[ "${fb_result}" == "success" && "${fb_state}" == "active" ]]; then
    pass firstboot-ran
else
    fail firstboot-ran "Result=${fb_result} ActiveState=${fb_state}"
fi
if [[ "$(systemctl is-enabled unattended-upgrades.service 2>/dev/null)" == "enabled" ]]; then
    pass unattended-upgrades-enabled
else
    fail unattended-upgrades-enabled "$(systemctl is-enabled unattended-upgrades.service 2>&1)"
fi

printf 'ASIROS_INSTALL_RESULT pass=%d fail=%d skip=%d\n' "${PASS}" "${FAIL}" "${SKIP}"
