#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

[[ $# -eq 2 ]] || die "usage: $0 <image-id> <artifact-directory>"
read_matrix_row "$1"
artifact_root="$(cd "$2" && pwd)"
image_dir="${artifact_root}/docker-images"
tar_path="${image_dir}/${TAR_NAME}"
checksum_path="${tar_path}.sha256"

require_command docker
require_command sha256sum
[[ -f "${tar_path}" ]] || die "image tar not found: ${tar_path}"
[[ -f "${checksum_path}" ]] || die "checksum not found: ${checksum_path}"

(cd "${image_dir}" && sha256sum -c "$(basename "${checksum_path}")")
docker load --input "${tar_path}"
"${REPO_ROOT}/scripts/verify-image.sh" "${IMAGE_ID}"
