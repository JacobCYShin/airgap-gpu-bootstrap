#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

usage() {
  cat <<'EOF'
Usage: build-images.sh <image-id|all> <artifact-directory> [--keep-image]
EOF
}

[[ $# -ge 2 && $# -le 3 ]] || { usage >&2; exit 2; }
target="$1"
artifact_root="$(mkdir -p "$2" && cd "$2" && pwd)"
keep_image=0
if [[ "${3:-}" == "--keep-image" ]]; then
  keep_image=1
elif [[ -n "${3:-}" ]]; then
  die "unknown option: $3"
fi

require_command docker
require_command sha256sum
require_command tee
docker info >/dev/null

if [[ "${target}" == "all" ]]; then
  while IFS= read -r id; do
    if [[ "${keep_image}" -eq 1 ]]; then
      "$0" "${id}" "${artifact_root}" --keep-image
    else
      "$0" "${id}" "${artifact_root}"
    fi
  done < <(matrix_ids)
  "${REPO_ROOT}/scripts/generate-manifest.sh" "${artifact_root}"
  exit 0
fi

read_matrix_row "${target}"
"${REPO_ROOT}/scripts/fetch-python-source.sh"

image_dir="${artifact_root}/docker-images"
log_dir="${artifact_root}/logs"
mkdir -p "${image_dir}" "${log_dir}"
tar_path="${image_dir}/${TAR_NAME}"
checksum_path="${tar_path}.sha256"
partial_path="${tar_path}.partial"
log_path="${log_dir}/${IMAGE_ID}.log"

if [[ -f "${tar_path}" && -f "${checksum_path}" ]]; then
  if (cd "${image_dir}" && sha256sum -c "$(basename "${checksum_path}")"); then
    echo "already complete: ${tar_path}"
    "${REPO_ROOT}/scripts/generate-manifest.sh" "${artifact_root}"
    exit 0
  fi
  die "checksum mismatch: ${tar_path}"
fi

if [[ -f "${tar_path}" && ! -f "${checksum_path}" ]]; then
  (cd "${image_dir}" && sha256sum "${TAR_NAME}" > "$(basename "${checksum_path}")")
  echo "checksum created for completed tar: ${tar_path}"
  "${REPO_ROOT}/scripts/generate-manifest.sh" "${artifact_root}"
  exit 0
fi

free_gib="$(available_gib "${artifact_root}")"
if (( free_gib < MIN_FREE_GIB )); then
  die "${artifact_root} has ${free_gib} GiB free; ${MIN_FREE_GIB} GiB required"
fi

rm -f "${partial_path}"
build_date="$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
vcs_ref="$(git -C "${REPO_ROOT}" rev-parse --short=12 HEAD 2>/dev/null || echo uncommitted)"

{
  echo "build_id=${IMAGE_ID}"
  echo "base=${CUDA_IMAGE}"
  echo "python=${PYTHON_VERSION}"
  echo "started=${build_date}"
  docker build --platform linux/amd64 \
    --build-arg "CUDA_IMAGE=${CUDA_IMAGE}" \
    --build-arg "PYTHON_VERSION=${PYTHON_VERSION}" \
    --build-arg "BUILD_DATE=${build_date}" \
    --build-arg "VCS_REF=${vcs_ref}" \
    --tag "${IMAGE_TAG}" \
    --file "${REPO_ROOT}/docker/Dockerfile.builder" \
    "${REPO_ROOT}"
  "${REPO_ROOT}/scripts/verify-image.sh" "${IMAGE_ID}"
  docker save --output "${partial_path}" "${IMAGE_TAG}"
  mv "${partial_path}" "${tar_path}"
  (cd "${image_dir}" && sha256sum "${TAR_NAME}" > "$(basename "${checksum_path}")")
  (cd "${image_dir}" && sha256sum -c "$(basename "${checksum_path}")")
  echo "finished=$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
} 2>&1 | tee "${log_path}"

if [[ "${keep_image}" -eq 0 ]]; then
  docker image rm "${IMAGE_TAG}" >/dev/null 2>&1 || echo "warning: image cleanup failed: ${IMAGE_TAG}" >&2
fi

"${REPO_ROOT}/scripts/generate-manifest.sh" "${artifact_root}"
echo "complete: ${tar_path}"
