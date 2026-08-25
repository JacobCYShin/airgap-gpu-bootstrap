#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

[[ $# -eq 1 ]] || die "usage: $0 <artifact-directory>"
artifact_root="$(mkdir -p "$1" && cd "$1" && pwd)"
image_dir="${artifact_root}/docker-images"
manifest="${artifact_root}/artifact-manifest.tsv"
tmp_manifest="${manifest}.partial"

printf 'id\tcuda_image\tpython_version\timage_tag\tfile\tbytes\tsha256\tstatus\n' > "${tmp_manifest}"
while IFS= read -r id; do
  read_matrix_row "${id}"
  tar_path="${image_dir}/${TAR_NAME}"
  if [[ -f "${tar_path}" && -f "${tar_path}.sha256" ]]; then
    bytes="$(stat -c '%s' "${tar_path}")"
    sha="$(awk 'NR == 1 {print $1}' "${tar_path}.sha256")"
    status=checksummed
  else
    bytes=0
    sha=-
    status=missing
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "${IMAGE_ID}" "${CUDA_IMAGE}" "${PYTHON_VERSION}" "${IMAGE_TAG}" \
    "${TAR_NAME}" "${bytes}" "${sha}" "${status}" >> "${tmp_manifest}"
done < <(matrix_ids)

mv "${tmp_manifest}" "${manifest}"
echo "manifest: ${manifest}"
