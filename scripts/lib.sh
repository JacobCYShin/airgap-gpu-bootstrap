#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE_MATRIX="${REPO_ROOT}/config/images.tsv"

die() {
  echo "error: $*" >&2
  exit 2
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || die "required command not found: $1"
}

matrix_ids() {
  awk -F '\t' '!/^#/ && NF {print $1}' "${IMAGE_MATRIX}"
}

matrix_row() {
  local id="$1"
  awk -F '\t' -v id="${id}" '!/^#/ && $1 == id {print; found=1} END {if (!found) exit 1}' "${IMAGE_MATRIX}"
}

read_matrix_row() {
  local id="$1"
  local row
  row="$(matrix_row "${id}")" || die "unknown image id: ${id}"
  IFS=$'\t' read -r IMAGE_ID CUDA_IMAGE PYTHON_VERSION IMAGE_TAG TAR_NAME MIN_FREE_GIB <<<"${row}"
  export IMAGE_ID CUDA_IMAGE PYTHON_VERSION IMAGE_TAG TAR_NAME MIN_FREE_GIB
}

available_gib() {
  local path="$1"
  local available_kib
  available_kib="$(df -Pk "${path}" | awk 'NR == 2 {print $4}')"
  echo $((available_kib / 1024 / 1024))
}
