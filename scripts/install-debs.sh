#!/usr/bin/env bash
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive
export TZ=Etc/UTC

DEB_DIR="${1:-/depot/debs/ubuntu22.04-amd64}"
[[ -f "${DEB_DIR}/Packages.gz" ]] || { echo "missing ${DEB_DIR}/Packages.gz" >&2; exit 2; }
[[ -f "${DEB_DIR}/SHA256SUMS" ]] || { echo "missing ${DEB_DIR}/SHA256SUMS" >&2; exit 2; }
(cd "${DEB_DIR}" && sha256sum -c SHA256SUMS)

source_list="$(mktemp)"
trap 'rm -f "${source_list}"' EXIT
printf 'deb [trusted=yes] file:%s ./\n' "${DEB_DIR}" > "${source_list}"

apt_options=(
  -o "Dir::Etc::sourcelist=${source_list}"
  -o 'Dir::Etc::sourceparts=-'
  -o 'Acquire::Languages=none'
  -o 'Acquire::AllowInsecureRepositories=true'
)

apt-get "${apt_options[@]}" update
mapfile -t packages < <(
  for deb in "${DEB_DIR}"/*.deb; do
    dpkg-deb -f "${deb}" Package
  done | sort -u
)
apt-get "${apt_options[@]}" install -y --no-install-recommends "${packages[@]}"

if command -v sshd >/dev/null 2>&1; then
  ssh-keygen -A
  install -d -m 0755 /run/sshd
  sshd -t
fi
