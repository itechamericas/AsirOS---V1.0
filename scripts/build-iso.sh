#!/usr/bin/env bash
set -euo pipefail

# AsirOS 1.0 — Hybrid UEFI + Legacy BIOS Bootable ISO Builder
# Produces: ${ASIROS_BUILD_ROOT}/out/AsirOS-1.0-amd64.iso
# Along with: .sha256, .manifest, .buildinfo, and CycloneDX 1.5 SBOM (.sbom.cdx.json)
# Note: Phase 1-2 alpha ISOs use standalone unsigned GRUB EFI (Secure Boot disabled in test VM);
# Phase 3/8 integrates Canonical shim-signed + grub-efi-amd64-signed for UEFI Secure Boot.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/base/config/asir-release.env"

log() { printf '[build-iso] %s\n' "$*"; }
die() { printf '[build-iso] ERROR: %s\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Linux" ]] || die "Must run inside an isolated Linux environment."
[[ "${EUID}" -eq 0 ]] || die "Please run with sudo: sudo ./scripts/build-iso.sh"

# Canonicalize & enforce safe isolated build root
BUILD_ROOT_CANON="$(realpath -m "${ASIROS_BUILD_ROOT}")"
case "${BUILD_ROOT_CANON}" in
    ""|"/"|"/bin"|"/boot"|"/dev"|"/etc"|"/home"|"/lib"|"/lib64"|"/proc"|"/root"|"/run"|"/sbin"|"/sys"|"/usr"|"/var")
        die "Refusing unsafe ASIROS_BUILD_ROOT='${BUILD_ROOT_CANON}'."
        ;;
esac

ROOTFS="${BUILD_ROOT_CANON}/rootfs"
STAGING="${BUILD_ROOT_CANON}/iso-staging"
OUT_DIR="${BUILD_ROOT_CANON}/out"
ISO_PATH="${OUT_DIR}/${ASIROS_ISO_FILENAME}"

[[ -d "${ROOTFS}/boot" ]] || die "Rootfs not found at ${ROOTFS}. Run sudo ./scripts/build-rootfs.sh first."

for tool in mksquashfs xorriso grub-mkstandalone grub-mkimage mkfs.vfat mmd mcopy sha256sum python3; do
    command -v "${tool}" >/dev/null 2>&1 || die "Missing tool: ${tool}. Run sudo ./scripts/setup-dev-env.sh."
done

log "Cleaning ISO staging directory: ${STAGING}"
rm -rf --one-file-system "${STAGING}"
mkdir -p "${STAGING}"/{live,boot/grub,EFI/boot,.disk} "${OUT_DIR}"

# Unique per-build ISO marker prevents USB volume-label spoofing in GRUB search
BUILD_MARKER_ID="$(python3 -c 'import uuid; print(uuid.uuid4().hex)')"
MARKER_REL=".disk/asiros-${BUILD_MARKER_ID}"
printf 'AsirOS %s (%s)\n' "${ASIROS_VERSION}" "${ASIROS_CODENAME}" > "${STAGING}/${MARKER_REL}"

# 1. Copy kernel and initrd from rootfs
VMLINUZ="$(find "${ROOTFS}/boot" -maxdepth 1 -type f -name 'vmlinuz-*' | sort -V | tail -n 1)"
INITRD="$(find "${ROOTFS}/boot" -maxdepth 1 -type f -name 'initrd.img-*' | sort -V | tail -n 1)"
[[ -n "${VMLINUZ}" && -f "${VMLINUZ}" ]] || die "Kernel image (vmlinuz-*) not found in ${ROOTFS}/boot."
[[ -n "${INITRD}" && -f "${INITRD}" ]] || die "Initrd image (initrd.img-*) not found in ${ROOTFS}/boot."

log "Kernel: $(basename "${VMLINUZ}") | Initrd: $(basename "${INITRD}")"
cp "${VMLINUZ}" "${STAGING}/live/vmlinuz"
cp "${INITRD}" "${STAGING}/live/initrd.img"

# 2. Compress rootfs into SquashFS (zstd), keeping /boot intact for installer unpackfs & dpkg --verify
log "Compressing rootfs into live/filesystem.squashfs (zstd)..."
mksquashfs "${ROOTFS}" "${STAGING}/live/filesystem.squashfs" \
    -comp zstd \
    -Xcompression-level 15 \
    -noappend

du -sx --block-size=1 "${ROOTFS}" | cut -f1 > "${STAGING}/live/filesystem.size"

# 3. Install GRUB configuration & font
cp "${REPO_ROOT}/boot/grub/grub.cfg" "${STAGING}/boot/grub/grub.cfg"
if [[ -f /usr/share/grub/unicode.pf2 ]]; then
    cp /usr/share/grub/unicode.pf2 "${STAGING}/boot/grub/unicode.pf2"
fi

# 4. Build UEFI bootable image (keep $prefix=(memdisk)/boot/grub so embedded GRUB modules load cleanly!)
log "Generating UEFI GRUB bootloader (x86_64-efi)..."
WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/asiros-iso-work.XXXXXX")"
trap 'rm -rf "${WORK_TMP}"' EXIT

cat > "${WORK_TMP}/grub-embed.cfg" <<EOF
search --no-floppy --set=root --file /${MARKER_REL}
configfile (\$root)/boot/grub/grub.cfg
EOF

grub-mkstandalone \
    --format=x86_64-efi \
    --output="${STAGING}/EFI/boot/bootx64.efi" \
    --locales="" \
    --fonts="" \
    "boot/grub/grub.cfg=${WORK_TMP}/grub-embed.cfg"

# Create 16 MiB FAT16 EFI System Partition image (appended once as GPT partition 2; not duplicated in staging)
dd if=/dev/zero of="${WORK_TMP}/efiboot.img" bs=1M count=16 status=none
mkfs.vfat -F 16 -n "ASIROS_EFI" "${WORK_TMP}/efiboot.img" >/dev/null
mmd -i "${WORK_TMP}/efiboot.img" ::/EFI ::/EFI/boot
mcopy -i "${WORK_TMP}/efiboot.img" "${STAGING}/EFI/boot/bootx64.efi" ::/EFI/boot/bootx64.efi

# 5. Build Legacy BIOS El Torito image (i386-pc-eltorito) for CD/DVD and hybrid USB boot.
# The disk-boot i386-pc core exceeds GRUB's 0x78000 limit once embedded, so use the
# El Torito format (as grub-mkrescue does) with a fixed, minimal set of built-in modules
# covering what boot/grub/grub.cfg needs: BIOS/ISO/GPT/MBR access, search, serial, and gfx.
log "Generating Legacy BIOS GRUB bootloader (i386-pc-eltorito)..."
GRUB_BIOS_MODULES=(
    biosdisk iso9660 part_msdos part_gpt
    search search_fs_file search_label search_fs_uuid
    configfile normal linux echo test sleep
    serial terminal terminfo
    gfxterm all_video font gzio loopback
)
grub-mkimage \
    --format=i386-pc-eltorito \
    --output="${WORK_TMP}/bios-eltorito.img" \
    --prefix=/boot/grub \
    --config="${WORK_TMP}/grub-embed.cfg" \
    --compression=xz \
    "${GRUB_BIOS_MODULES[@]}"

cp "${WORK_TMP}/bios-eltorito.img" "${STAGING}/boot/grub/bios.img"

# Ship the i386-pc module directory so any `insmod` beyond the built-in set above resolves at
# runtime from $prefix=/boot/grub/i386-pc (UEFI embeds every module in its memdisk instead).
mkdir -p "${STAGING}/boot/grub/i386-pc"
cp /usr/lib/grub/i386-pc/*.mod /usr/lib/grub/i386-pc/*.lst "${STAGING}/boot/grub/i386-pc/"

# 6. Assemble hybrid UEFI + BIOS ISO with xorriso
log "Assembling hybrid ISO: ${ISO_PATH}"
xorriso \
    -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "${ASIROS_ISO_VOLUME_ID}" \
    -output "${ISO_PATH}" \
    --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img \
    -eltorito-boot boot/grub/bios.img \
        -no-emul-boot \
        -boot-load-size 4 \
        -boot-info-table \
        --grub2-boot-info \
    -eltorito-alt-boot \
        -e --interval:appended_partition_2:all:: \
        -no-emul-boot \
    -append_partition 2 0xef "${WORK_TMP}/efiboot.img" \
    -appended_part_as_gpt \
    "${STAGING}"

# 7. Checksums, BuildInfo, and CycloneDX 1.5 SBOM
log "Generating SHA-256 checksum, buildinfo, and CycloneDX SBOM..."
(cd "${OUT_DIR}" && sha256sum "${ASIROS_ISO_FILENAME}" > "${ASIROS_ISO_FILENAME}.sha256")

GIT_SHA="$(git -C "${REPO_ROOT}" rev-parse --short HEAD 2>/dev/null || echo 'unknown')"
cat > "${OUT_DIR}/AsirOS-${ASIROS_VERSION}-${ASIROS_ARCH}.buildinfo" <<EOF
PRODUCT=${ASIROS_NAME}
VERSION=${ASIROS_VERSION}
CODENAME=${ASIROS_CODENAME}
ARCH=${ASIROS_ARCH}
UBUNTU_SUITE=${ASIROS_UBUNTU_SUITE}
PROFILE=${ASIROS_PROFILE}
GIT_COMMIT=${GIT_SHA}
BUILD_UTC=$(date -u +%Y-%m-%dT%H:%M:%SZ)
ISO_SIZE_BYTES=$(stat -c%s "${ISO_PATH}")
EOF

MANIFEST_PATH="${OUT_DIR}/AsirOS-${ASIROS_VERSION}-${ASIROS_ARCH}.manifest"
SBOM_PATH="${OUT_DIR}/AsirOS-${ASIROS_VERSION}-${ASIROS_ARCH}.sbom.cdx.json"

if command -v syft >/dev/null 2>&1; then
    syft "dir:${ROOTFS}" -o "cyclonedx-json=${SBOM_PATH}"
else
    [[ -f "${MANIFEST_PATH}" ]] || die "No SBOM source: syft is not installed and ${MANIFEST_PATH} is missing (run build-rootfs.sh)."
    python3 - "${MANIFEST_PATH}" "${SBOM_PATH}" "${ASIROS_VERSION}" <<'PYEOF'
import datetime, json, sys, urllib.parse, uuid
manifest, out_path, version = sys.argv[1], sys.argv[2], sys.argv[3]
components = []
with open(manifest, "r", encoding="utf-8") as fh:
    for line in fh:
        parts = line.strip().split("\t")
        if len(parts) == 3:
            pkg, ver, arch = parts
            namespace = "asiros" if pkg.startswith("asir-") else "ubuntu"
            ver_enc = urllib.parse.quote(ver, safe=".-+_")
            components.append({
                "type": "library",
                "name": pkg,
                "version": ver,
                "purl": f"pkg:deb/{namespace}/{pkg}@{ver_enc}?arch={arch}"
            })
bom = {
    "bomFormat": "CycloneDX",
    "specVersion": "1.5",
    "serialNumber": f"urn:uuid:{uuid.uuid4()}",
    "version": 1,
    "metadata": {
        "timestamp": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "component": {"type": "operating-system", "name": "AsirOS", "version": version}
    },
    "components": components
}
with open(out_path, "w", encoding="utf-8") as out:
    json.dump(bom, out, indent=2)
PYEOF
fi

log "ISO build complete!"
ls -lh "${OUT_DIR}"/AsirOS-"${ASIROS_VERSION}"-"${ASIROS_ARCH}"*
