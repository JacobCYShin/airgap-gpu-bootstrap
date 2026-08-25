#!/usr/bin/env bash
set -Eeuo pipefail

[[ $# -eq 1 ]] || { echo "usage: $0 <directory>" >&2; exit 2; }
root="$(cd "$1" && pwd)"
count=0

while IFS= read -r -d '' sidecar; do
  directory="$(dirname "${sidecar}")"
  filename="$(basename "${sidecar}")"
  (cd "${directory}" && sha256sum -c "${filename}")
  count=$((count + 1))
done < <(find "${root}" -type f -name '*.sha256' -print0)

(( count > 0 )) || { echo "no .sha256 files found under ${root}" >&2; exit 2; }
echo "verified ${count} checksum files"
