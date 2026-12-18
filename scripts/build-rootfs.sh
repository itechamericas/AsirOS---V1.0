#!/usr/bin/env bash
set -euo pipefail

# AsirOS 1.0 — Isolated Root Filesystem Builder (Phase 2 Milestone 1 & Beyond)
# Constructs a clean Ubuntu LTS-derived AsirOS rootfs inside ${ASIROS_BUILD_ROOT}/rootfs.
# STRICT ISOLATION: Never modifies the host OS; validates all inputs and paths before execution.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/base/config/asir-release.env"

log() { printf '[build-rootfs] %s\n' "$*"; }
die() { printf '[build-rootfs] ERROR: %s\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Linux" ]] || die "Must run inside an isolated Linux environment."
[[ "${EUID}" -eq 0 ]] || die "Please run with sudo: sudo ./scripts/build-rootfs.sh"

# Strict input validation (blocks command/sed/shell injection from env or CI inputs)
[[ "${ASIROS_UBUNTU_SUITE}" =~ ^(noble|resolute)$ ]] || die "Invalid ASIROS_UBUNTU_SUITE='${ASIROS_UBUNTU_SUITE}'."
[[ "${ASIROS_PROFILE}" =~ ^(minimal|desktop)$ ]] || die "Invalid ASIROS_PROFILE='${ASIROS_PROFILE}'."
[[ "${ASIROS_LIVE_USER}" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]] || die "Invalid ASIROS_LIVE_USER='${ASIROS_LIVE_USER}'."
[[ "${ASIROS_HOSTNAME}" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]] || die "Invalid ASIROS_HOSTNAME='${ASIROS_HOSTNAME}'."
[[ "${ASIROS_UBUNTU_MIRROR}" =~ ^https?://[A-Za-z0-9._:/-]+$ ]] || die "Invalid ASIROS_UBUNTU_MIRROR."
[[ "${ASIROS_UBUNTU_SECURITY_MIRROR}" =~ ^https?://[A-Za-z0-9._:/-]+$ ]] || die "Invalid ASIROS_UBUNTU_SECURITY_MIRROR."

if [[ "${ASIROS_PROFILE}" == "desktop" && "${ASIROS_UBUNTU_SUITE}" == "noble" ]]; then
    die "ASIROS_PROFILE=desktop requires ASIROS_UBUNTU_SUITE=resolute (Qt 6.8 + KWin 6). See docs/adr/0001-ubuntu-lts-baseline.md."
fi

# Canonicalize & enforce safe isolated build root (reject '/' and core OS trees)
BUILD_ROOT_CANON="$(realpath -m "${ASIROS_BUILD_ROOT}")"
case "${BUILD_ROOT_CANON}" in
    ""|"/"|"/bin"|"/boot"|"/dev"|"/etc"|"/home"|"/lib"|"/lib64"|"/proc"|"/root"|"/run"|"/sbin"|"/sys"|"/usr"|"/var")
        die "Refusing unsafe ASIROS_BUILD_ROOT='${BUILD_ROOT_CANON}'."
        ;;
esac

ROOTFS="${BUILD_ROOT_CANON}/rootfs"
OUT_DIR="${BUILD_ROOT_CANON}/out"
DEBS_DIR="${BUILD_ROOT_CANON}/debs"

mkdir -p "${BUILD_ROOT_CANON}" "${OUT_DIR}"
FSTYPE="$(df -PT "${BUILD_ROOT_CANON}" | awk 'NR==2 {print $2}')"
case "${FSTYPE}" in
    ntfs|fuseblk|drvfs|9p|cifs|vfat)
        die "Refusing to build rootfs on non-POSIX filesystem '${FSTYPE}' (${BUILD_ROOT_CANON})."
        ;;
esac

# Strict unmount handler — never allow rm -rf if any chroot mount remains active
unmount_chroot() {
    # Cleanup is best-effort; restore errexit afterwards so the rest of the build still fails fast.
    local restore_errexit=0
    [[ $- == *e* ]] && restore_errexit=1
    set +e
    rm -f "${ROOTFS}/usr/sbin/policy-rc.d" 2>/dev/null || true
    for mnt in dev/pts dev proc sys run; do
        if mountpoint -q "${ROOTFS}/${mnt}" 2>/dev/null; then
            if command -v fuser >/dev/null 2>&1; then
                fuser -km "${ROOTFS}/${mnt}" >/dev/null 2>&1 || true
            fi
            umount "${ROOTFS}/${mnt}" 2>/dev/null || true
        fi
    done
    if (( restore_errexit )); then
        set -e
    fi
}
trap unmount_chroot EXIT INT TERM

assert_no_active_mounts() {
    if [[ -d "${ROOTFS}" ]] && findmnt -R "${ROOTFS}" >/dev/null 2>&1; then
        die "Active mounts still remain under ${ROOTFS}. Refusing rm -rf to protect host filesystems."
    fi
}

mount_chroot() {
    mount --bind /dev "${ROOTFS}/dev"
    mount --bind /dev/pts "${ROOTFS}/dev/pts"
    mount -t proc proc "${ROOTFS}/proc"
    mount -t sysfs sysfs "${ROOTFS}/sys"
    mount -t tmpfs tmpfs "${ROOTFS}/run"
}

read_pkg_list() {
    local list_file="$1"
    grep -Ev '^\s*(#|$)' "${list_file}"
}

log "Profile: ${ASIROS_PROFILE} | Ubuntu Suite: ${ASIROS_UBUNTU_SUITE} | Arch: ${ASIROS_ARCH}"
log "Preparing fresh isolated rootfs at ${ROOTFS}..."
unmount_chroot
assert_no_active_mounts
rm -rf --one-file-system "${ROOTFS}"
mkdir -p "${ROOTFS}"

UBUNTU_KEYRING="/usr/share/keyrings/ubuntu-archive-keyring.gpg"
[[ -f "${UBUNTU_KEYRING}" ]] || die "Ubuntu archive keyring missing: ${UBUNTU_KEYRING}"

# 1. Bootstrap base Ubuntu LTS rootfs with explicit keyring binding
if command -v mmdebstrap >/dev/null 2>&1; then
    log "Bootstrapping with mmdebstrap (${ASIROS_UBUNTU_SUITE})..."
    mmdebstrap \
        --arch="${ASIROS_ARCH}" \
        --variant=minbase \
        --keyring="${UBUNTU_KEYRING}" \
        --components="main,restricted,universe,multiverse" \
        "${ASIROS_UBUNTU_SUITE}" \
        "${ROOTFS}" \
        "${ASIROS_UBUNTU_MIRROR}"
elif command -v debootstrap >/dev/null 2>&1; then
    log "Bootstrapping with debootstrap (${ASIROS_UBUNTU_SUITE})..."
    DEBOOTSTRAP_SCRIPT=""
    if [[ ! -f "/usr/share/debootstrap/scripts/${ASIROS_UBUNTU_SUITE}" ]]; then
        DEBOOTSTRAP_SCRIPT="/usr/share/debootstrap/scripts/gutsy"
    fi
    debootstrap \
        --arch="${ASIROS_ARCH}" \
        --variant=minbase \
        --keyring="${UBUNTU_KEYRING}" \
        --components="main,restricted,universe,multiverse" \
        "${ASIROS_UBUNTU_SUITE}" \
        "${ROOTFS}" \
        "${ASIROS_UBUNTU_MIRROR}" \
        ${DEBOOTSTRAP_SCRIPT:+${DEBOOTSTRAP_SCRIPT}}
else
    die "Neither mmdebstrap nor debootstrap is installed. Run sudo ./scripts/setup-dev-env.sh."
fi

# 2. Configure DEB822 official Ubuntu LTS APT sources via safe literal substitution
log "Configuring official Ubuntu LTS APT repositories..."
rm -f "${ROOTFS}/etc/apt/sources.list"
mkdir -p "${ROOTFS}/etc/apt/sources.list.d"
python3 - \
    "${REPO_ROOT}/base/apt/ubuntu.sources.template" \
    "${ROOTFS}/etc/apt/sources.list.d/ubuntu.sources" \
    "${ASIROS_UBUNTU_SUITE}" \
    "${ASIROS_UBUNTU_MIRROR}" \
    "${ASIROS_UBUNTU_SECURITY_MIRROR}" <<'PYEOF'
import sys
src, dst, suite, mirror, sec_mirror = sys.argv[1:6]
text = open(src, "r", encoding="utf-8").read()
text = (
    text.replace("__UBUNTU_SUITE__", suite)
        .replace("__UBUNTU_MIRROR__", mirror)
        .replace("__UBUNTU_SECURITY_MIRROR__", sec_mirror)
)
open(dst, "w", encoding="utf-8").write(text)
PYEOF

# Prevent daemons from starting inside chroot during package installation
cat > "${ROOTFS}/usr/sbin/policy-rc.d" <<'EOF'
#!/bin/sh
exit 101
EOF
chmod 0755 "${ROOTFS}/usr/sbin/policy-rc.d"

# Temporary DNS resolution for chroot build ONLY (replaced by systemd-resolved stub symlink before packaging)
if [[ -r /etc/resolv.conf ]]; then
    cp -L /etc/resolv.conf "${ROOTFS}/etc/resolv.conf"
fi

mount_chroot

# 3. Install package manifests
mapfile -t PKGS < <(read_pkg_list "${REPO_ROOT}/base/packages/minimal.list")
if [[ "${ASIROS_PROFILE}" == "desktop" ]]; then
    mapfile -t SEC_PKGS < <(read_pkg_list "${REPO_ROOT}/base/packages/security.list")
    mapfile -t ADE_PKGS < <(read_pkg_list "${REPO_ROOT}/base/packages/desktop-ade.list")
    PKGS+=("${SEC_PKGS[@]}" "${ADE_PKGS[@]}")
fi
# Phase 3.5 graphical installer: live-only packages (purged from installed systems by the
# installer's target-setup step) plus packages an installed system keeps (GRUB, LUKS, filesystems).
mapfile -t INSTALLER_LIVE_PKGS < <(read_pkg_list "${REPO_ROOT}/base/packages/installer-live.list")
mapfile -t INSTALLER_TARGET_PKGS < <(read_pkg_list "${REPO_ROOT}/base/packages/installer-target.list")
# Packages that only the installer asked for: the profile's own lists keep theirs on installed systems.
# comm needs both inputs in its own collation order: pin sort and comm to the C locale.
mapfile -t INSTALLER_ONLY_PKGS < <(LC_ALL=C comm -23 <(printf '%s\n' "${INSTALLER_LIVE_PKGS[@]}" | LC_ALL=C sort -u) \
    <(printf '%s\n' "${PKGS[@]}" "${INSTALLER_TARGET_PKGS[@]}" | LC_ALL=C sort -u))
PKGS+=("${INSTALLER_LIVE_PKGS[@]}" "${INSTALLER_TARGET_PKGS[@]}")

# Ubuntu's falkon postinst links /usr/share/qt5/qtwebengine_dictionaries without creating
# /usr/share/qt5, which does not exist on a Qt 6-only system; the failed ln aborts the install.
install -d -m0755 "${ROOTFS}/usr/share/qt5"
log "Installing ${#PKGS[@]} packages inside chroot..."
chroot "${ROOTFS}" /usr/bin/env DEBIAN_FRONTEND=noninteractive apt-get update
chroot "${ROOTFS}" /usr/bin/env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${PKGS[@]}"

# 4. Install allowlisted, SHA-256 verified native AsirOS .deb packages
if [[ -f "${DEBS_DIR}/SHA256SUMS" ]]; then
    log "Verifying & installing allowlisted native AsirOS packages from ${DEBS_DIR}..."
    (cd "${DEBS_DIR}" && sha256sum -c SHA256SUMS)
    mkdir -p "${ROOTFS}/tmp/asir-debs"
    cp "${DEBS_DIR}"/asir-base_*.deb "${DEBS_DIR}"/asir-branding_*.deb "${ROOTFS}/tmp/asir-debs/"
    chroot "${ROOTFS}" /usr/bin/env DEBIAN_FRONTEND=noninteractive bash -c 'apt-get install -y /tmp/asir-debs/asir-base_*.deb /tmp/asir-debs/asir-branding_*.deb'
    rm -rf "${ROOTFS}/tmp/asir-debs"
else
    die "Prebuilt native packages (SHA256SUMS + asir-base + asir-branding) missing in ${DEBS_DIR}. Run ./scripts/build-packages.sh first."
fi

# 5. Apply security, kernel, networking, and locale configurations
log "Applying AsirOS security hardening & networking overlays..."
install -Dm0644 "${REPO_ROOT}/security/nftables/nftables.conf" "${ROOTFS}/etc/nftables.conf"
# systemd-sysctl applies files from all sysctl.d dirs sorted by file name; "99-zz-" sorts after
# Ubuntu's /usr/lib/sysctl.d/99-protect-links.conf, which would otherwise reset fs.protected_fifos=1.
install -Dm0644 "${REPO_ROOT}/security/sysctl/99-asiros-hardening.conf" "${ROOTFS}/etc/sysctl.d/99-zz-asiros-hardening.conf"
install -Dm0644 "${REPO_ROOT}/kernel/modprobe/asiros-blacklist.conf" "${ROOTFS}/etc/modprobe.d/asiros-blacklist.conf"
install -Dm0644 "${REPO_ROOT}/security/apparmor/usr.libexec.asiros-firstboot" "${ROOTFS}/etc/apparmor.d/usr.libexec.asiros-firstboot"
install -Dm0644 "${REPO_ROOT}/security/pam/asiros-pwquality.conf" "${ROOTFS}/etc/security/pwquality.conf.d/99-asiros.conf"
install -Dm0644 "${REPO_ROOT}/security/polkit/10-asiros-admin.rules" "${ROOTFS}/etc/polkit-1/rules.d/10-asiros-admin.rules"
install -Dm0644 "${REPO_ROOT}/networking/NetworkManager/10-asiros-privacy.conf" "${ROOTFS}/etc/NetworkManager/conf.d/10-asiros-privacy.conf"
install -Dm0644 "${REPO_ROOT}/networking/NetworkManager/10-globally-managed-devices.conf" "${ROOTFS}/etc/NetworkManager/conf.d/10-globally-managed-devices.conf"
install -Dm0644 "${REPO_ROOT}/networking/resolved/10-asiros-dns.conf" "${ROOTFS}/etc/systemd/resolved.conf.d/10-asiros-dns.conf"
install -Dm0644 "${REPO_ROOT}/configurations/i18n/locale.conf" "${ROOTFS}/etc/locale.conf"
install -Dm0644 "${REPO_ROOT}/configurations/i18n/locale.conf" "${ROOTFS}/etc/default/locale"
install -Dm0644 "${REPO_ROOT}/base/config/lsb-release" "${ROOTFS}/etc/lsb-release"
install -Dm0644 "${REPO_ROOT}/base/config/issue" "${ROOTFS}/etc/issue"

# Hostname & loopback /etc/hosts
printf '%s\n' "${ASIROS_HOSTNAME}" > "${ROOTFS}/etc/hostname"
cat > "${ROOTFS}/etc/hosts" <<EOF
127.0.0.1 localhost
127.0.1.1 ${ASIROS_HOSTNAME}
::1       localhost ip6-localhost ip6-loopback
EOF

# Generate UTF-8 locales (English, Persian/Dari, Arabic)
log "Generating UTF-8 locales (en_US, fa_IR, ar_SA)..."
chroot "${ROOTFS}" bash -c '
    sed -i -E "s/^# (en_US\.UTF-8|fa_IR\.UTF-8|ar_SA\.UTF-8)/\1/" /etc/locale.gen
    locale-gen en_US.UTF-8 fa_IR.UTF-8 ar_SA.UTF-8
'

# 6. Live session account setup — ZERO hardcoded passwords!
# Root password is locked; ephemeral live user autologins on local TTY1 only.
# Serial autologin is gated strictly on kernel cmdline 'asiros.serial_autologin=1' (QEMU test entry only).
log "Configuring passwordless local live console session (root locked, SSH disabled)..."
# shellcheck disable=SC2016  # the script expands its own "$1" inside the chroot
chroot "${ROOTFS}" bash -c '
    set -euo pipefail
    live_user="$1"
    passwd -l root
    getent group netdev >/dev/null 2>&1 || groupadd --system netdev
    if ! id -u "${live_user}" >/dev/null 2>&1; then
        useradd -m -s /bin/bash -G sudo,adm,netdev "${live_user}"
    fi
    id -u "${live_user}" >/dev/null
    passwd -l "${live_user}"
' _ "${ASIROS_LIVE_USER}" || die "Failed to create live session user '${ASIROS_LIVE_USER}' in rootfs."

mkdir -p "${ROOTFS}/etc/sudoers.d"
printf '%s ALL=(ALL:ALL) NOPASSWD: ALL\n' "${ASIROS_LIVE_USER}" > "${ROOTFS}/etc/sudoers.d/90-asiros-live"
chmod 0440 "${ROOTFS}/etc/sudoers.d/90-asiros-live"

mkdir -p "${ROOTFS}/etc/systemd/system/getty@tty1.service.d"
cat > "${ROOTFS}/etc/systemd/system/getty@tty1.service.d/autologin.conf" <<EOF
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin ${ASIROS_LIVE_USER} --noclear %I \$TERM
EOF

mkdir -p "${ROOTFS}/etc/systemd/system/serial-getty@ttyS0.service.d"
cat > "${ROOTFS}/etc/systemd/system/serial-getty@ttyS0.service.d/autologin.conf" <<EOF
[Unit]
ConditionKernelCommandLine=asiros.serial_autologin=1

[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin ${ASIROS_LIVE_USER} --keep-baud 115200,57600,38400,9600 %I \$TERM
EOF

# Live session only: unattended-upgrades.service is a shutdown-hook daemon (~20 MiB RSS) that
# does nothing useful on a live session, and it pushes idle RAM past the 250 MiB Milestone 1
# target. Masking it here leaves the package and its APT policy in place for installed systems.
ln -sfn /dev/null "${ROOTFS}/etc/systemd/system/unattended-upgrades.service"

# 6b. Graphical installer (Phase 3.5): Calamares configuration, session launcher, target-setup
# script, and the firmware-specific GRUB packages the target-setup step installs offline.
log "Installing AsirOS graphical installer (Calamares) configuration..."
rm -rf "${ROOTFS}/etc/calamares"
mkdir -p "${ROOTFS}/etc/calamares/modules" "${ROOTFS}/etc/calamares/branding/asiros"
install -m0644 "${REPO_ROOT}/installer/calamares/settings.conf" "${ROOTFS}/etc/calamares/settings.conf"
install -m0644 "${REPO_ROOT}/installer/calamares/modules/"*.conf "${ROOTFS}/etc/calamares/modules/"
install -m0644 "${REPO_ROOT}/installer/calamares/branding/asiros/"* "${ROOTFS}/etc/calamares/branding/asiros/"
install -Dm0755 "${REPO_ROOT}/installer/scripts/asiros-installer-session" "${ROOTFS}/usr/libexec/asiros-installer/session"
install -Dm0755 "${REPO_ROOT}/installer/scripts/asiros-installer-target-setup" "${ROOTFS}/usr/libexec/asiros-installer/target-setup"
install -Dm0644 "${REPO_ROOT}/services/systemd/asiros-installer.service" "${ROOTFS}/etc/systemd/system/asiros-installer.service"
install -Dm0644 "${REPO_ROOT}/installer/systemd/sddm-installer-mode.conf" \
    "${ROOTFS}/etc/systemd/system/sddm.service.d/10-asiros-installer-mode.conf"
# target-setup marks these automatically installed, so autoremove drops only those nothing still needs.
mkdir -p "${ROOTFS}/usr/share/asiros-installer"
printf '%s\n' "${INSTALLER_ONLY_PKGS[@]}" > "${ROOTFS}/usr/share/asiros-installer/installer-live.list"
# The removeuser module and the target-setup script both name the live account literally.
grep -qx "username: ${ASIROS_LIVE_USER}" "${ROOTFS}/etc/calamares/modules/removeuser.conf" \
    || die "installer/calamares/modules/removeuser.conf does not name ASIROS_LIVE_USER='${ASIROS_LIVE_USER}'."
grep -qx "LIVE_USER=\"${ASIROS_LIVE_USER}\"" "${ROOTFS}/usr/libexec/asiros-installer/target-setup" \
    || die "asiros-installer-target-setup does not name ASIROS_LIVE_USER='${ASIROS_LIVE_USER}'."
BOOTLOADER_DEBS="${ROOTFS}/usr/share/asiros-installer/bootloader"
rm -rf "${BOOTLOADER_DEBS}"
mkdir -p "${BOOTLOADER_DEBS}"
# apt-get download verifies each .deb against the signed archive metadata fetched above.
# grub-gfxpayload-lists: a grub-pc dependency that the live image does not otherwise contain;
# without it dpkg leaves grub-pc unconfigured and every BIOS install fails.
chroot "${ROOTFS}" bash -c 'cd /usr/share/asiros-installer/bootloader && apt-get download grub-pc grub-gfxpayload-lists grub-efi-amd64'
for pkg in grub-pc grub-gfxpayload-lists grub-efi-amd64; do
    compgen -G "${BOOTLOADER_DEBS}/${pkg}_*.deb" >/dev/null || die "Failed to bundle ${pkg} for the installer."
done

# Apply systemd presets cleanly (fail hard if critical security services cannot be enabled)
chroot "${ROOTFS}" systemctl preset-all
chroot "${ROOTFS}" systemctl enable \
    NetworkManager.service \
    systemd-resolved.service \
    systemd-timesyncd.service \
    nftables.service \
    apparmor.service \
    asiros-firstboot.service \
    asiros-installer.service \
    serial-getty@ttyS0.service

# Phase 4 desktop profile: install ADE Wayland session, QML shell, KWin defaults, and SDDM branding
if [[ "${ASIROS_PROFILE}" == "desktop" ]]; then
    log "Installing Asir Desktop Environment (ADE) session, KWin defaults, and SDDM theme..."
    install -Dm0755 "${REPO_ROOT}/desktop/session/asiros-session" "${ROOTFS}/usr/libexec/asiros-session"
    install -Dm0755 "${REPO_ROOT}/desktop/session/asiros-shell" "${ROOTFS}/usr/libexec/asiros-shell"
    install -Dm0644 "${REPO_ROOT}/desktop/session/asiros-ade.desktop" "${ROOTFS}/usr/share/wayland-sessions/asiros-ade.desktop"
    # The shell's QML: AsirDesktop.qml (layer-shell desktop, run by asiros-shell-bin) and its
    # components, plus ShellRoot.qml (single-window fallback). Components resolve each other
    # from this one directory, so every file is installed.
    for qml in "${REPO_ROOT}"/desktop/shell/qml/*.qml; do
        install -Dm0644 "${qml}" "${ROOTFS}/usr/share/asiros/ade/$(basename "${qml}")"
    done
    [[ -f "${ROOTFS}/usr/share/asiros/ade/AsirDesktop.qml" ]] || die "desktop/shell/qml/AsirDesktop.qml missing."
    # KWin grants the shell its restricted window-management protocol (the dock's task list)
    # by matching the binary to this desktop file's X-KDE-Wayland-Interfaces.
    install -Dm0644 "${REPO_ROOT}/desktop/session/org.asiros.shell.desktop" \
        "${ROOTFS}/usr/share/applications/org.asiros.shell.desktop"
    install -Dm0644 "${REPO_ROOT}/desktop/session/asiros-about.desktop" \
        "${ROOTFS}/usr/share/applications/asiros-about.desktop"
    install -Dm0644 "${REPO_ROOT}/branding/logos/asiros-logo-dark.svg" "${ROOTFS}/usr/share/asiros/branding/asiros-logo-dark.svg"
    install -Dm0644 "${REPO_ROOT}/branding/logos/asiros-logo-light.svg" "${ROOTFS}/usr/share/asiros/branding/asiros-logo-light.svg"
    # plasma-workspace is installed for its libraries and QML (task manager, screen locker,
    # Overview), not as a session: SDDM offers only the AsirOS session.
    rm -f "${ROOTFS}/usr/share/wayland-sessions/plasma.desktop" "${ROOTFS}"/usr/share/xsessions/plasma*.desktop
    # Application launching for the QML shell: asiros-launch: URLs -> /usr/libexec/asiros-launch.
    install -Dm0755 "${REPO_ROOT}/desktop/session/asiros-launch" "${ROOTFS}/usr/libexec/asiros-launch"
    install -Dm0644 "${REPO_ROOT}/desktop/session/asiros-launch.desktop" "${ROOTFS}/usr/share/applications/asiros-launch.desktop"
    # System bridge: the shell reads real state from Ubuntu's CLI tools and changes it through
    # allow-listed asiros-system: URLs -> /usr/libexec/asiros-system.
    install -Dm0755 "${REPO_ROOT}/desktop/session/asiros-system" "${ROOTFS}/usr/libexec/asiros-system"
    install -Dm0644 "${REPO_ROOT}/desktop/session/asiros-system.desktop" "${ROOTFS}/usr/share/applications/asiros-system.desktop"
    install -Dm0755 "${REPO_ROOT}/desktop/session/asiros-config-migrate" "${ROOTFS}/usr/libexec/asiros-config-migrate"
    install -Dm0644 "${REPO_ROOT}/desktop/session/ade-mimeapps.list" "${ROOTFS}/usr/share/asiros/xdg/ade-mimeapps.list"
    install -Dm0644 "${REPO_ROOT}/desktop/session/ade-mimeapps.list" "${ROOTFS}/etc/xdg/ade-mimeapps.list"
    chroot "${ROOTFS}" update-desktop-database -q /usr/share/applications
    # Live ISO only: the live user (locked password) may install apps; target-setup removes this.
    install -Dm0644 "${REPO_ROOT}/security/polkit/49-asiros-live-packagekit.rules" \
        "${ROOTFS}/etc/polkit-1/rules.d/49-asiros-live-packagekit.rules"
    grep -q "subject.user === \"${ASIROS_LIVE_USER}\"" "${ROOTFS}/etc/polkit-1/rules.d/49-asiros-live-packagekit.rules" \
        || die "security/polkit/49-asiros-live-packagekit.rules does not name ASIROS_LIVE_USER='${ASIROS_LIVE_USER}'."
    # Live ISO only: no idle/resume screen lock for the password-locked live account;
    # target-setup removes this so installed systems lock as usual.
    install -Dm0644 "${REPO_ROOT}/desktop/session/kscreenlockerrc.live" "${ROOTFS}/etc/xdg/kscreenlockerrc"
    # Live account only: Meta+L would start KDE's password locker; the shell's Lock button shows
    # the password-free AsirLiveLock instead. removeuser deletes this home on install.
    install -Dm0644 "${REPO_ROOT}/desktop/session/kglobalshortcutsrc.live" \
        "${ROOTFS}/home/${ASIROS_LIVE_USER}/.config/kglobalshortcutsrc"
    chroot "${ROOTFS}" chown -R "${ASIROS_LIVE_USER}:${ASIROS_LIVE_USER}" "/home/${ASIROS_LIVE_USER}/.config"
    # Live ISO only: "Install AsirOS" in the dock and launcher, opened once at live login; it
    # replaces Calamares' generic "Install System" entry. target-setup removes it.
    install -Dm0644 "${REPO_ROOT}/desktop/session/asiros-install.desktop" \
        "${ROOTFS}/usr/share/applications/asiros-install.desktop"
    rm -f "${ROOTFS}/usr/share/applications/calamares.desktop"
    # Boot splash: the AsirOS logo (watermark.png) with the stock spinner and dialog images.
    log "Installing the AsirOS boot splash (Plymouth)..."
    command -v rsvg-convert >/dev/null 2>&1 || die "rsvg-convert not found (install librsvg2-bin; see scripts/setup-dev-env.sh)."
    PLY_THEME="${ROOTFS}/usr/share/plymouth/themes/asiros"
    PLY_SPINNER="${ROOTFS}/usr/share/plymouth/themes/spinner"
    [[ -f "${PLY_THEME}/asiros.plymouth" ]] || die "asir-branding did not install the AsirOS Plymouth theme."
    # Width only, so the 512x360 logo keeps its shape (a square size stretched it).
    rsvg-convert -w 228 -o "${PLY_THEME}/watermark.png" "${REPO_ROOT}/branding/logos/asiros-logo-dark.svg"
    cp "${PLY_SPINNER}"/throbber-*.png "${PLY_THEME}/"
    for img in bullet entry lock capslock keyboard keymap-render; do
        if [[ -f "${PLY_SPINNER}/${img}.png" ]]; then
            cp "${PLY_SPINNER}/${img}.png" "${PLY_THEME}/"
        fi
    done
    chroot "${ROOTFS}" update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth \
        /usr/share/plymouth/themes/asiros/asiros.plymouth 200
    chroot "${ROOTFS}" update-alternatives --set default.plymouth /usr/share/plymouth/themes/asiros/asiros.plymouth
    if [[ -x "${ROOTFS}/usr/sbin/plymouth-set-default-theme" ]]; then
        chroot "${ROOTFS}" plymouth-set-default-theme asiros
    fi
    install -Dm0644 "${REPO_ROOT}/desktop/compositor/kwinrc.asiros" "${ROOTFS}/etc/xdg/kwinrc"
    install -Dm0644 "${REPO_ROOT}/desktop/compositor/kwinrulesrc.asiros" "${ROOTFS}/etc/xdg/kwinrulesrc"
    mkdir -p "${ROOTFS}/usr/share/kwin-wayland/effects"
    rm -rf "${ROOTFS}/usr/share/kwin-wayland/effects/asiros-overview"
    cp -a "${REPO_ROOT}/desktop/compositor/effects/asiros-overview" "${ROOTFS}/usr/share/kwin-wayland/effects/"
    mkdir -p "${ROOTFS}/usr/share/asiros/qml/AsirDesign"
    cp -a "${REPO_ROOT}/desktop/design-system/qml/AsirDesign/." "${ROOTFS}/usr/share/asiros/qml/AsirDesign/"
    install -Dm0644 "${REPO_ROOT}/desktop/sddm/10-asiros.conf" "${ROOTFS}/etc/sddm.conf.d/10-asiros.conf"
    install -Dm0644 "${REPO_ROOT}/desktop/sddm/20-asiros-live-autologin.conf" "${ROOTFS}/etc/sddm.conf.d/20-asiros-live-autologin.conf"
    mkdir -p "${ROOTFS}/usr/share/sddm/themes/asiros"
    cp -a "${REPO_ROOT}/desktop/sddm/theme/." "${ROOTFS}/usr/share/sddm/themes/asiros/"
    # SDDM owns the first virtual terminal; the live tty1 autologin would block the login screen.
    rm -f "${ROOTFS}/etc/systemd/system/getty@tty1.service.d/autologin.conf"
    rmdir --ignore-fail-on-non-empty "${ROOTFS}/etc/systemd/system/getty@tty1.service.d" 2>/dev/null || true
    # Native ADE module (real PTY terminal + live system status). Compiled inside the
    # rootfs against the same Qt 6 libraries the image ships, then the build tools are purged.
    log "Building the AsirOS native shell module (terminal + system status) in the rootfs..."
    mapfile -t SHELL_BUILD_PKGS < <(read_pkg_list "${REPO_ROOT}/base/packages/desktop-shell-build.list")
    chroot "${ROOTFS}" env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${SHELL_BUILD_PKGS[@]}" \
        || die "Failed to install native shell build dependencies."
    rm -rf "${ROOTFS}/tmp/asiros-shell-native"
    mkdir -p "${ROOTFS}/tmp/asiros-shell-native"
    cp -a "${REPO_ROOT}/desktop/shell/native/." "${ROOTFS}/tmp/asiros-shell-native/"
    # shellcheck disable=SC2016  # "$(nproc)" must expand inside the chroot, not on the build host
    chroot "${ROOTFS}" bash -c '
        set -euo pipefail
        cmake -S /tmp/asiros-shell-native -B /tmp/asiros-shell-native/build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
        cmake --build /tmp/asiros-shell-native/build -j"$(nproc)"
        cmake --install /tmp/asiros-shell-native/build
    ' || die "Failed to compile the AsirOS native shell module."
    rm -rf "${ROOTFS}/tmp/asiros-shell-native"

    # Standard Linux / KDE community applications (Dolphin, Konsole, Kate, Discover,
    # Spectacle, Okular, Gwenview, Ark, Epiphany, htop, Plasma System Monitor, KDE Partition
    # Manager) are installed from Ubuntu APT via base/packages/desktop-ade.list.

    chroot "${ROOTFS}" env DEBIAN_FRONTEND=noninteractive apt-get purge -y "${SHELL_BUILD_PKGS[@]}" \
        || die "Failed to purge native shell build dependencies."
    chroot "${ROOTFS}" env DEBIAN_FRONTEND=noninteractive apt-get autoremove -y --purge
    # Populate Discover's AppStream catalog and pre-configure Flathub so Home / All Applications
    # loads immediately out of the box (both APT and Flatpak apps).
    chroot "${ROOTFS}" apt-get update || true
    chroot "${ROOTFS}" appstreamcli refresh-cache --force || true
    chroot "${ROOTFS}" flatpak remote-add --if-not-exists --system flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
    chroot "${ROOTFS}" apt-get clean

    chroot "${ROOTFS}" systemctl enable sddm.service
    chroot "${ROOTFS}" systemctl set-default graphical.target
fi

# 7. Rebuild initramfs with live-boot & verify DPKG integrity
log "Updating initramfs and verifying DPKG/APT integrity..."
chroot "${ROOTFS}" update-initramfs -u -k all
chroot "${ROOTFS}" dpkg --audit

# Record complete package manifest for SBOM & reproducibility
# shellcheck disable=SC2016  # ${Package} etc. are dpkg-query format fields, not shell variables
chroot "${ROOTFS}" dpkg-query -W -f='${Package}\t${Version}\t${Architecture}\n' | sort > "${OUT_DIR}/AsirOS-${ASIROS_VERSION}-${ASIROS_ARCH}.manifest"

# Clean APT caches, restore systemd-resolved stub symlink, and mark machine-id uninitialized for firstboot
chroot "${ROOTFS}" apt-get clean
rm -rf "${ROOTFS}/var/lib/apt/lists/"* "${ROOTFS}/tmp/"* "${ROOTFS}/var/tmp/"*
rm -f "${ROOTFS}/etc/resolv.conf"
ln -s ../run/systemd/resolve/stub-resolv.conf "${ROOTFS}/etc/resolv.conf"
printf 'uninitialized\n' > "${ROOTFS}/etc/machine-id"
rm -f "${ROOTFS}/var/lib/dbus/machine-id"

unmount_chroot
assert_no_active_mounts
trap - EXIT INT TERM

log "AsirOS rootfs built cleanly at: ${ROOTFS}"
log "Package manifest written to: ${OUT_DIR}/AsirOS-${ASIROS_VERSION}-${ASIROS_ARCH}.manifest"
