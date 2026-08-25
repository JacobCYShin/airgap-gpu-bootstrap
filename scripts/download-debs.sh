#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

UBUNTU_IMAGE="ubuntu:22.04@sha256:79676deb51ebb02885b0b9d33788e78a37cf1045ad79d1bb04c6a222c3556b3d"
LOCK_FILE="${REPO_ROOT}/manifests/ubuntu22.04-amd64-packages.lock"
refresh_lock=0
if [[ "${1:-}" == "--refresh-lock" ]]; then
  refresh_lock=1
  shift
fi
[[ $# -le 1 ]] || die "usage: $0 [--refresh-lock] [destination]"
DEST_DIR="${1:-${REPO_ROOT}/artifacts/debs/ubuntu22.04-amd64}"
DEST_DIR="$(mkdir -p "${DEST_DIR}" && cd "${DEST_DIR}" && pwd)"
[[ -f "${LOCK_FILE}" ]] || die "missing package lock: ${LOCK_FILE}"

require_command docker
docker info >/dev/null
mkdir -p "${DEST_DIR}/partial"

if [[ "${refresh_lock}" -eq 1 ]]; then
  rm -f "${DEST_DIR}"/*.deb
  mapfile -t collector_images < <(
    {
      printf '%s\n' "${UBUNTU_IMAGE}"
      awk -F '\t' '!/^#/ && NF {print $2}' "${IMAGE_MATRIX}"
    } | LC_ALL=C sort -u
  )
else
  collector_images=("${UBUNTU_IMAGE}")
fi

for collector_image in "${collector_images[@]}"; do
  docker pull --platform linux/amd64 "${collector_image}"
  docker run --rm --platform linux/amd64 \
    --env "REFRESH_LOCK=${refresh_lock}" \
    --volume "${DEST_DIR}:/out" \
    --volume "${LOCK_FILE}:/packages.lock:ro" \
    --volume "${REPO_ROOT}/config/os-packages.txt:/os-packages.txt:ro" \
    "${collector_image}" bash -lc '
      set -Eeuo pipefail
      export DEBIAN_FRONTEND=noninteractive
      if [[ "${REFRESH_LOCK}" == "1" ]]; then
        mapfile -t packages < <(grep -Ev "^[[:space:]]*(#|$)" /os-packages.txt)
        reinstall=()
      else
        mapfile -t packages < <(grep -Ev "^[[:space:]]*(#|$)" /packages.lock)
        reinstall=(--reinstall)
      fi
      apt-get update
      apt-get --download-only -y --no-install-recommends "${reinstall[@]}" \
        -o Dir::Cache::archives=/out \
        -o Dir::Cache::archives/partial=/out/partial \
        install "${packages[@]}"
    '
done

docker run --rm --platform linux/amd64 \
  --volume "${DEST_DIR}:/repo" \
  "${UBUNTU_IMAGE}" bash -lc '
    set -Eeuo pipefail
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y --no-install-recommends dpkg-dev
    cd /repo
    for deb in ./*.deb; do dpkg-deb -f "${deb}" Package; done | LC_ALL=C sort -u > PACKAGES.txt
    for deb in ./*.deb; do
      printf "%s=%s\n" "$(dpkg-deb -f "${deb}" Package)" "$(dpkg-deb -f "${deb}" Version)"
    done | LC_ALL=C sort -u > PACKAGES.lock
    dpkg-scanpackages . /dev/null > Packages
    gzip -9fk Packages
  '

rm -rf "${DEST_DIR}/partial"
if [[ "${refresh_lock}" -eq 1 ]]; then
  cp "${DEST_DIR}/PACKAGES.lock" "${LOCK_FILE}"
elif ! cmp -s \
  <(grep -Ev '^[[:space:]]*(#|$)' "${LOCK_FILE}" | LC_ALL=C sort -u) \
  <(LC_ALL=C sort -u "${DEST_DIR}/PACKAGES.lock"); then
  die "downloaded package set differs from ${LOCK_FILE}"
fi
lock_sha256="$(sha256sum "${LOCK_FILE}" | awk '{print $1}')"
matrix_sha256="$(sha256sum "${IMAGE_MATRIX}" | awk '{print $1}')"
printf 'format_version=1\nubuntu_image=%s\narchitecture=linux/amd64\npackage_lock_sha256=%s\nimage_matrix_sha256=%s\ncreated_utc=%s\n' \
  "${UBUNTU_IMAGE}" "${lock_sha256}" "${matrix_sha256}" "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" \
  > "${DEST_DIR}/BUNDLE-METADATA"
(
  cd "${DEST_DIR}"
  sha256sum ./*.deb Packages Packages.gz PACKAGES.txt PACKAGES.lock BUNDLE-METADATA > SHA256SUMS
)
echo "local APT repository: ${DEST_DIR}"
