#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

UBUNTU_IMAGE="ubuntu:22.04@sha256:79676deb51ebb02885b0b9d33788e78a37cf1045ad79d1bb04c6a222c3556b3d"
LOCK_FILE="${REPO_ROOT}/manifests/ubuntu22.04-amd64-packages.lock"
[[ $# -eq 1 ]] || die "usage: $0 <deb-directory>"
deb_dir="$(cd "$1" && pwd)"
[[ -f "${deb_dir}/Packages.gz" ]] || die "missing Packages.gz in ${deb_dir}"
[[ -f "${deb_dir}/BUNDLE-METADATA" ]] || die "missing BUNDLE-METADATA in ${deb_dir}"
grep -Fqx "ubuntu_image=${UBUNTU_IMAGE}" "${deb_dir}/BUNDLE-METADATA" || \
  die "bundle was created for a different Ubuntu base image"
lock_sha256="$(sha256sum "${LOCK_FILE}" | awk '{print $1}')"
grep -Fqx "package_lock_sha256=${lock_sha256}" "${deb_dir}/BUNDLE-METADATA" || \
  die "bundle was created from a different package lock"
matrix_sha256="$(sha256sum "${IMAGE_MATRIX}" | awk '{print $1}')"
grep -Fqx "image_matrix_sha256=${matrix_sha256}" "${deb_dir}/BUNDLE-METADATA" || \
  die "bundle was created from a different image matrix"

require_command docker
docker image inspect "${UBUNTU_IMAGE}" >/dev/null 2>&1 || \
  die "${UBUNTU_IMAGE} must be pulled before the network-disabled test"

docker run --rm --network none --platform linux/amd64 \
  --volume "${deb_dir}:/depot:ro" \
  --volume "${REPO_ROOT}/scripts/install-debs.sh:/install-debs.sh:ro" \
  "${UBUNTU_IMAGE}" bash -lc '
    set -Eeuo pipefail
    bash /install-debs.sh /depot
    command -v ffmpeg
    command -v git
    command -v cmake
    command -v ninja
    command -v sshd
    sshd -t
  '

echo "verified offline APT bundle: ${deb_dir}"
