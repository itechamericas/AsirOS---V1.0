#!/usr/bin/env bash
set -euo pipefail

# AsirOS 1.0 — Signed APT Repository Builder (OS & Standalone ADE)
# Publishes SHA-256 verified asir-*.deb and asiros-*.deb packages from ${ASIROS_BUILD_ROOT}/debs
# into a reprepro-managed, GPG-signed APT repository at ${ASIROS_BUILD_ROOT}/repo, exports the
# public archive key, and verifies the InRelease & Release.gpg signatures before succeeding.
#
# Signing key (never committed to Git, never generated silently):
#   ASIROS_REPO_SIGNING_KEY=<40-hex fingerprint>  key already present in the caller's GnuPG keyring
#   --dev-key                                     ephemeral passphrase-less key in the build root,
#                                                 for local/QEMU/CI testing ONLY (never publish it)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/base/config/asir-release.env"

log() { printf '[build-repo] %s\n' "$*"; }
die() { printf '[build-repo] ERROR: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<EOF
Usage: $0 [--dev-key] [--codename <suite>] [--repo-url <url>]

  --dev-key           Generate/reuse an INSECURE passphrase-less signing key under
                      \${ASIROS_BUILD_ROOT}/repo-dev-gnupg for local testing only.
  --codename <suite>  Override APT suite codename (default from repositories/conf/distributions).
  --repo-url <url>    HTTPS URI to write into asiros.sources (default: file://\${APT_REPO}).

Without --dev-key, ASIROS_REPO_SIGNING_KEY must hold the fingerprint of a signing key
already available in your GnuPG keyring (offline/HSM key at release time).
EOF
}

DEV_KEY="false"
CODENAME_OVERRIDE=""
REPO_URL=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --dev-key) DEV_KEY="true"; shift ;;
        --codename)
            [[ $# -ge 2 ]] || die "--codename requires a value."
            CODENAME_OVERRIDE="$2"; shift 2 ;;
        --repo-url)
            [[ $# -ge 2 ]] || die "--repo-url requires a value."
            REPO_URL="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; die "Unknown option: $1" ;;
    esac
done

[[ "$(uname -s)" == "Linux" ]] || die "Must run on Linux."
for tool in reprepro gpg gpgv sha256sum; do
    command -v "${tool}" >/dev/null 2>&1 || die "Missing tool: ${tool}. Run sudo ./scripts/setup-dev-env.sh."
done

BUILD_ROOT_CANON="$(realpath -m "${ASIROS_BUILD_ROOT}")"
case "${BUILD_ROOT_CANON}" in
    ""|"/"|"/bin"|"/boot"|"/dev"|"/etc"|"/home"|"/lib"|"/lib64"|"/proc"|"/root"|"/run"|"/sbin"|"/sys"|"/usr"|"/var")
        die "Refusing unsafe ASIROS_BUILD_ROOT='${BUILD_ROOT_CANON}'."
        ;;
esac

DEBS_DIR="${BUILD_ROOT_CANON}/debs"
APT_REPO="${BUILD_ROOT_CANON}/repo"
DIST_TEMPLATE="${REPO_ROOT}/repositories/conf/distributions"
CODENAME="${CODENAME_OVERRIDE:-$(awk -F': *' '/^Codename:/ {print $2; exit}' "${DIST_TEMPLATE}")}"
[[ "${CODENAME}" =~ ^[a-z][a-z0-9-]*$ ]] || die "Invalid Codename '${CODENAME}'."

# 1. Verify the native packages before publishing anything
[[ -f "${DEBS_DIR}/SHA256SUMS" ]] || die "Missing ${DEBS_DIR}/SHA256SUMS. Run ./scripts/build-packages.sh first."
log "Verifying package checksums in ${DEBS_DIR}..."
(cd "${DEBS_DIR}" && sha256sum --strict -c SHA256SUMS)
mapfile -t DEBS < <(find "${DEBS_DIR}" -maxdepth 1 -type f \( -name 'asir-*.deb' -o -name 'asiros-*.deb' \) | sort)
(( ${#DEBS[@]} > 0 )) || die "No asir-*.deb or asiros-*.deb packages found in ${DEBS_DIR}."

# 2. Resolve the signing key
if [[ "${DEV_KEY}" == "true" ]]; then
    export GNUPGHOME="${BUILD_ROOT_CANON}/repo-dev-gnupg"
    mkdir -p "${GNUPGHOME}"
    chmod 0700 "${GNUPGHOME}"
    if ! gpg --batch --list-secret-keys --with-colons 2>/dev/null | grep -q '^sec'; then
        log "WARNING: generating an INSECURE passphrase-less development key in ${GNUPGHOME}."
        gpg --batch --pinentry-mode loopback --passphrase '' --quick-gen-key \
            "AsirOS Development Archive (INSECURE, local testing only) <dev-archive@asiros.invalid>" \
            ed25519 sign 90d
    fi
    SIGN_KEY="$(gpg --batch --list-secret-keys --with-colons | awk -F: '/^fpr:/ {print $10; exit}')"
else
    SIGN_KEY="${ASIROS_REPO_SIGNING_KEY:-}"
    [[ -n "${SIGN_KEY}" ]] || { usage >&2; die "Set ASIROS_REPO_SIGNING_KEY or pass --dev-key."; }
fi
[[ "${SIGN_KEY}" =~ ^[0-9A-F]{40}$ ]] || die "Signing key must be a 40-character uppercase hex fingerprint (got '${SIGN_KEY}')."
gpg --batch --list-secret-keys "${SIGN_KEY}" >/dev/null 2>&1 || die "Secret key ${SIGN_KEY} is not available in the GnuPG keyring."
log "Signing with key ${SIGN_KEY}"

# 3. Recreate the repository from the tracked distributions template (+ SignWith)
log "Publishing ${#DEBS[@]} package(s) into ${APT_REPO} (codename ${CODENAME})..."
rm -rf --one-file-system "${APT_REPO}"
mkdir -p "${APT_REPO}/conf"
grep -Ev '^\s*#' "${DIST_TEMPLATE}" \
    | sed "s/^Codename: .*/Codename: ${CODENAME}/" \
    > "${APT_REPO}/conf/distributions"
printf 'SignWith: %s\n' "${SIGN_KEY}" >> "${APT_REPO}/conf/distributions"

for deb in "${DEBS[@]}"; do
    reprepro --basedir "${APT_REPO}" includedeb "${CODENAME}" "${deb}"
done
reprepro --basedir "${APT_REPO}" export "${CODENAME}"

# 4. Export the public archive key, fingerprint file, and DEB822 source definition
gpg --batch --export "${SIGN_KEY}" > "${APT_REPO}/asiros-archive-keyring.gpg"
printf '%s\n' "${SIGN_KEY}" > "${APT_REPO}/SIGNING_KEY_FINGERPRINT"
SOURCE_URI="${REPO_URL:-file://${APT_REPO}}"
cat > "${APT_REPO}/asiros.sources" <<EOF
# AsirOS ${ASIROS_VERSION} signed APT repository (OS & standalone ADE packages).
Types: deb
URIs: ${SOURCE_URI}
Suites: ${CODENAME}
Components: main
Signed-By: /usr/share/keyrings/asiros-archive-keyring.gpg
EOF

# 5. Verify the signatures with only the exported public key (what clients will trust)
INRELEASE="${APT_REPO}/dists/${CODENAME}/InRelease"
[[ -f "${INRELEASE}" ]] || die "InRelease was not generated (is SignWith honoured?)."
gpgv --keyring "${APT_REPO}/asiros-archive-keyring.gpg" "${INRELEASE}" \
    || die "InRelease signature verification FAILED."
gpgv --keyring "${APT_REPO}/asiros-archive-keyring.gpg" \
    "${APT_REPO}/dists/${CODENAME}/Release.gpg" "${APT_REPO}/dists/${CODENAME}/Release" \
    || die "Release.gpg signature verification FAILED."

log "Signed repository ready: ${APT_REPO}"
reprepro --basedir "${APT_REPO}" list "${CODENAME}"
