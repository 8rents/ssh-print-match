#!/usr/bin/env bash
# ssh-print-match.sh - Compare an SSH key's fingerprint against a fingerprint file.

set -euo pipefail

VERSION="1.0.0"
LAST_MODIFIED="2026-12-03"
SCRIPT_NAME="$(basename "$0")"

show_help() {
    cat <<EOF
Usage:
  $SCRIPT_NAME <fingerprint_file> <ssh_key_file>
  $SCRIPT_NAME <key_prefix>
  $SCRIPT_NAME [OPTIONS]

Compares an SSH key's fingerprint (public or private key) against a fingerprint file.
Both the fingerprint file and key file must reside in the same directory.

Examples:
  $SCRIPT_NAME ed25519.fingerprint ed25519.pub
  $SCRIPT_NAME ed25519   # Looks for ./ed25519.fingerprint and ./ed25519.pub

Options:
  -h, --help      Show this help message and exit
  -v, --version   Display semantic version number and last modification date
EOF
}

show_version() {
    echo "$SCRIPT_NAME $VERSION ($LAST_MODIFIED)"
}

error_exit() {
    echo "Error: $1" >&2
    exit 1
}

# Parse flags
if [[ $# -eq 0 ]]; then
    show_help
    exit 1
fi

case "${1:-}" in
    -h|--help)
        show_help
        exit 0
        ;;
    -v|--version)
        show_version
        exit 0
        ;;
esac

# Resolve parameters
if [[ $# -eq 1 ]]; then
    PREFIX="${1%.fingerprint}"
    PREFIX="${PREFIX%.pub}"
    FINGERPRINT_FILE="${PREFIX}.fingerprint"
    KEY_FILE="${PREFIX}.pub"
elif [[ $# -eq 2 ]]; then
    FINGERPRINT_FILE="$1"
    KEY_FILE="$2"
else
    error_exit "Expected 1 or 2 arguments, got $#. Run '$SCRIPT_NAME --help' for usage."
fi

# Validate dependencies
if ! command -v ssh-keygen >/dev/null 2>&1; then
    error_exit "'ssh-keygen' is not installed or not in PATH."
fi

# Validate files exist
if [[ ! -f "$FINGERPRINT_FILE" ]]; then
    error_exit "Fingerprint file not found: $FINGERPRINT_FILE"
fi

if [[ ! -f "$KEY_FILE" ]]; then
    error_exit "SSH key file not found: $KEY_FILE"
fi

# Ensure both files are in the same directory
FP_DIR="$(cd "$(dirname "$FINGERPRINT_FILE")" && pwd)"
KEY_DIR="$(cd "$(dirname "$KEY_FILE")" && pwd)"

if [[ "$FP_DIR" != "$KEY_DIR" ]]; then
    error_exit "Fingerprint file and SSH key must be in the same folder ('$FP_DIR' != '$KEY_DIR')."
fi

# 1 & 2. Read fingerprint file contents and determine hash/encryption type
FINGERPRINT_CONTENTS="$(<"$FINGERPRINT_FILE")"
# Trim trailing whitespace
FINGERPRINT_CONTENTS="${FINGERPRINT_CONTENTS%"${FINGERPRINT_CONTENTS##*[![:space:]]}"}"

if [[ -z "$FINGERPRINT_CONTENTS" ]]; then
    error_exit "Fingerprint file is empty: $FINGERPRINT_FILE"
fi

HASH_OPT=()
if [[ "$FINGERPRINT_CONTENTS" == *"SHA256:"* ]]; then
    HASH_OPT=(-E sha256)
elif [[ "$FINGERPRINT_CONTENTS" == *"MD5:"* ]] || [[ "$FINGERPRINT_CONTENTS" =~ ([0-9a-fA-F]{2}:){15}[0-9a-fA-F]{2} ]]; then
    HASH_OPT=(-E md5)
fi

# 3. Compute the key's fingerprint using ssh-keygen
if ! KEY_FINGERPRINT="$(ssh-keygen -l "${HASH_OPT[@]}" -f "$KEY_FILE" 2>&1)"; then
    error_exit "Failed to read fingerprint from '$KEY_FILE': $KEY_FINGERPRINT"
fi
KEY_FINGERPRINT="${KEY_FINGERPRINT%"${KEY_FINGERPRINT##*[![:space:]]}"}"

# 4. Compare and output result
if [[ "$KEY_FINGERPRINT" == "$FINGERPRINT_CONTENTS" ]]; then
    printf '✅  %s and %s match\n' "$FINGERPRINT_FILE" "$KEY_FILE"
    exit 0
else
    printf '❌\tNOT A MATCH!\n'
    printf '\t%s\n' "$FINGERPRINT_FILE"
    printf '\tDOES NOT MATCH WITH\n'
    printf '\t%s\n\n' "$KEY_FILE"
    printf '\tYou should be careful trusting these keys!\n\n'
    printf '\tKey Fingerprint Output:\n\n'
    printf '%s\n\n' "$KEY_FINGERPRINT"
    printf '\tFingerprint File Contents:\n\n'
    printf '%s\n' "$FINGERPRINT_CONTENTS"
    exit 1
fi