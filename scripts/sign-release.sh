#!/usr/bin/env bash
# AsirOS 1.0 — Phase 10 Release Signing & Provenance Generator
# Verifies ISO checksums and produces detached GPG signatures (.asc) + provenance bundle.
# Never hardcodes keys; requires ASIROS_RELEASE_GPG_KEY (fingerprint/key ID) in environment.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/base/config/asir-release.env"

OUT_DIR="${1:-${ASIROS_BUILD_ROOT}/out}"
ISO_FILE="${OUT_DIR}/${ASIROS_ISO_NAME}"
SHA_FILE="${ISO_FILE}.sha256"
SBOM_FILE="${OUT_DIR}/${ASIROS_ISO_NAME%.iso}.sbom.cdx.json"
MANIFEST_FILE="${OUT_DIR}/${ASIROS_ISO_NAME%.iso}.manifest"
BUILDINFO_FILE="${OUT_DIR}/${ASIROS_ISO_NAME%.iso}.buildinfo"

die() { echo "[sign-release] ERROR: $*" >&2; exit 1; }
log() { echo "[sign-release] $*"; }

[[ -n "${ASIROS_RELEASE_GPG_KEY:-}" ]] || die "Set ASIROS_RELEASE_GPG_KEY=<GPG_KEY_FINGERPRINT> before signing."
command -v gpg >/dev/null 2>&1 || die "gpg not found."
[[ -f "${ISO_FILE}" ]] || die "ISO not found: ${ISO_FILE}"
[[ -f "${SHA_FILE}" ]] || die "Checksum file not found: ${SHA_FILE}"

log "Verifying SHA-256 checksum..."
(cd "${OUT_DIR}" && sha256sum -c "$(basename "${SHA_FILE}")")

for artifact in "${ISO_FILE}" "${SHA_FILE}" "${SBOM_FILE}" "${MANIFEST_FILE}" "${BUILDINFO_FILE}"; do
    if [[ -f "${artifact}" ]]; then
        log "Signing $(basename "${artifact}")..."
        gpg --batch --yes --armor --detach-sign --local-user "${ASIROS_RELEASE_GPG_KEY}" \
            --output "${artifact}.asc" "${artifact}"
    fi
done

PROVENANCE="${OUT_DIR}/RELEASE_PROVENANCE.txt"
{
    echo "AsirOS ${ASIROS_VERSION} (${ASIROS_CODENAME}) — Release Provenance"
    echo "Signed UTC : $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "Signing Key: ${ASIROS_RELEASE_GPG_KEY}"
    echo "Git Commit : $(git -C "${REPO_ROOT}" rev-parse --short HEAD 2>/dev/null || echo unknown)"
    echo "SHA-256    : $(cat "${SHA_FILE}")"
} > "${PROVENANCE}"

log "Release signing complete. Provenance written to: ${PROVENANCE}"
