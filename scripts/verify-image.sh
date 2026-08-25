#!/usr/bin/env bash
set -Eeuo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

[[ $# -eq 1 ]] || die "usage: $0 <image-id>"
read_matrix_row "$1"
require_command docker

docker image inspect "${IMAGE_TAG}" >/dev/null
docker run --rm "${IMAGE_TAG}" bash -lc "
  set -Eeuo pipefail
  command -v ffmpeg
  command -v git
  command -v cmake
  command -v ninja
  command -v gcc
  command -v g++
  command -v sshd
  command -v nvcc
  python --version
  python -c 'import sys; assert sys.version_info[:2] == tuple(map(int, \"${PYTHON_VERSION}\".split(\".\")))'
  sshd -t
  nvcc --version
"

echo "verified image: ${IMAGE_TAG}"
