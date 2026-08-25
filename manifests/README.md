# Artifact manifests

`scripts/generate-manifest.sh` writes `artifact-manifest.tsv` beside generated image tar files. It records the matrix ID, pinned base, Python version, image tag, filename, size, checksum, and status.

Generated manifests describe external artifacts and are not committed with large binaries.

`ubuntu22.04-amd64-packages.lock` is the reviewed input for the local APT bundle. It contains package names and exact versions, not package files.
