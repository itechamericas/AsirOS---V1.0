#!/usr/bin/env bash
# AsirOS 1.0 — Phase 8 ISO SBOM Vulnerability Scanner
# Scans the generated CycloneDX SBOM with grype or trivy and fails on Critical CVEs.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/base/config/asir-release.env"

SBOM_PATH="${1:-${ASIROS_BUILD_ROOT}/out/${ASIROS_ISO_NAME%.iso}.sbom.cdx.json}"
OUT_DIR="${REPO_ROOT}/build/test-results"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"

die() { echo "[security-scan] ERROR: $*" >&2; exit 1; }
log() { echo "[security-scan] $*"; }

[[ -f "${SBOM_PATH}" ]] || die "SBOM not found: ${SBOM_PATH}. Build the ISO first."
mkdir -p "${OUT_DIR}"

if command -v grype >/dev/null 2>&1; then
    REPORT="${OUT_DIR}/grype-${STAMP}.json"
    log "Scanning ${SBOM_PATH} with grype (fail-on critical)..."
    grype "sbom:${SBOM_PATH}" --fail-on critical -o json > "${REPORT}"
    log "Report saved: ${REPORT}"
elif command -v trivy >/dev/null 2>&1; then
    REPORT="${OUT_DIR}/trivy-${STAMP}.json"
    log "Scanning ${SBOM_PATH} with trivy (fail-on CRITICAL)..."
    trivy sbom "${SBOM_PATH}" --severity CRITICAL,HIGH --exit-code 1 --format json --output "${REPORT}"
    log "Report saved: ${REPORT}"
else
    die "Neither 'grype' nor 'trivy' is installed. Install one on the Linux build VM to run Phase 8 CVE scans."
fi
