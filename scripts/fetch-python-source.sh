#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

PYTHON_VERSION="3.11.15"
PYTHON_FILE="Python-${PYTHON_VERSION}.tgz"
PYTHON_SHA256="f4de1b10bd6c70cbb9fa1cd71fc5038b832747a74ee59d599c69ce4846defb50"
PYTHON_URL="https://www.python.org/ftp/python/${PYTHON_VERSION}/${PYTHON_FILE}"
DEST_DIR="${1:-${REPO_ROOT}/artifacts/python-src}"
DEST_FILE="${DEST_DIR}/${PYTHON_FILE}"

require_command curl
require_command sha256sum
mkdir -p "${DEST_DIR}"

if [[ -f "${DEST_FILE}" ]] && echo "${PYTHON_SHA256}  ${DEST_FILE}" | sha256sum -c - >/dev/null 2>&1; then
  echo "verified: ${DEST_FILE}"
  exit 0
fi

tmp_file="${DEST_FILE}.partial"
rm -f "${tmp_file}"
curl --fail --location --retry 3 --output "${tmp_file}" "${PYTHON_URL}"
echo "${PYTHON_SHA256}  ${tmp_file}" | sha256sum -c -
mv "${tmp_file}" "${DEST_FILE}"
echo "ready: ${DEST_FILE}"
